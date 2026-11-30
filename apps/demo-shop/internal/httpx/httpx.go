// Package httpx holds the shared HTTP plumbing: Prometheus-style metrics,
// health endpoints and structured access logs. Standard library only.
package httpx

import (
	"fmt"
	"log/slog"
	"net/http"
	"sort"
	"strings"
	"sync"
	"time"
)

// Latency buckets in seconds (used for SLO: 95% of requests < 300ms).
var buckets = []float64{0.005, 0.01, 0.025, 0.05, 0.1, 0.3, 0.5, 1, 2.5}

type key struct{ method, path, code string }

// Metrics is a minimal request counter + latency histogram.
type Metrics struct {
	mu      sync.Mutex
	service string
	count   map[key]uint64
	hist    map[string][]uint64 // path -> bucket counts (+Inf last)
	sum     map[string]float64
	total   map[string]uint64
}

func NewMetrics(service string) *Metrics {
	return &Metrics{service: service, count: map[key]uint64{}, hist: map[string][]uint64{},
		sum: map[string]float64{}, total: map[string]uint64{}}
}

func (m *Metrics) observe(method, path string, code int, d time.Duration) {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.count[key{method, path, fmt.Sprint(code)}]++
	h, ok := m.hist[path]
	if !ok {
		h = make([]uint64, len(buckets)+1)
		m.hist[path] = h
	}
	s := d.Seconds()
	for i, b := range buckets {
		if s <= b {
			h[i]++
		}
	}
	h[len(buckets)]++
	m.sum[path] += s
	m.total[path]++
}

// ServeHTTP writes the Prometheus text exposition format.
func (m *Metrics) ServeHTTP(w http.ResponseWriter, _ *http.Request) {
	m.mu.Lock()
	defer m.mu.Unlock()
	w.Header().Set("Content-Type", "text/plain; version=0.0.4")
	var b strings.Builder
	b.WriteString("# TYPE http_requests_total counter\n")
	keys := make([]key, 0, len(m.count))
	for k := range m.count {
		keys = append(keys, k)
	}
	sort.Slice(keys, func(i, j int) bool { return fmt.Sprint(keys[i]) < fmt.Sprint(keys[j]) })
	for _, k := range keys {
		fmt.Fprintf(&b, "http_requests_total{service=%q,method=%q,path=%q,code=%q} %d\n", m.service, k.method, k.path, k.code, m.count[k])
	}
	b.WriteString("# TYPE http_request_duration_seconds histogram\n")
	paths := make([]string, 0, len(m.hist))
	for p := range m.hist {
		paths = append(paths, p)
	}
	sort.Strings(paths)
	for _, p := range paths {
		h := m.hist[p]
		for i, le := range buckets {
			fmt.Fprintf(&b, "http_request_duration_seconds_bucket{service=%q,path=%q,le=\"%g\"} %d\n", m.service, p, le, h[i])
		}
		fmt.Fprintf(&b, "http_request_duration_seconds_bucket{service=%q,path=%q,le=\"+Inf\"} %d\n", m.service, p, h[len(buckets)])
		fmt.Fprintf(&b, "http_request_duration_seconds_sum{service=%q,path=%q} %g\n", m.service, p, m.sum[p])
		fmt.Fprintf(&b, "http_request_duration_seconds_count{service=%q,path=%q} %d\n", m.service, p, m.total[p])
	}
	_, _ = w.Write([]byte(b.String()))
}

type recorder struct {
	http.ResponseWriter
	code int
}

func (r *recorder) WriteHeader(c int) { r.code = c; r.ResponseWriter.WriteHeader(c) }

// Instrument wraps a handler with metrics and a JSON access log.
func (m *Metrics) Instrument(path string, h http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		rec := &recorder{ResponseWriter: w, code: http.StatusOK}
		h.ServeHTTP(rec, r)
		d := time.Since(start)
		m.observe(r.Method, path, rec.code, d)
		slog.Info("request", "method", r.Method, "path", r.URL.Path, "code", rec.code, "duration_ms", d.Milliseconds())
	})
}

// Health registers liveness and readiness probes.
func Health(mux *http.ServeMux, ready func() error) {
	mux.HandleFunc("/healthz", func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write([]byte("ok")) })
	mux.HandleFunc("/readyz", func(w http.ResponseWriter, _ *http.Request) {
		if ready != nil {
			if err := ready(); err != nil {
				http.Error(w, err.Error(), http.StatusServiceUnavailable)
				return
			}
		}
		_, _ = w.Write([]byte("ready"))
	})
}
