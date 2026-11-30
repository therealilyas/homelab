// frontend renders the shop page from the catalog API.
package main

import (
	"encoding/json"
	"fmt"
	"html/template"
	"log/slog"
	"net/http"
	"os"
	"time"

	"github.com/therealilyas/homelab/apps/demo-shop/internal/httpx"
)

var version = "dev"

type product struct {
	ID         int    `json:"id"`
	Name       string `json:"name"`
	PriceCents int    `json:"price_cents"`
}

var page = template.Must(template.New("p").Funcs(template.FuncMap{
	"price": func(c int) string { return fmt.Sprintf("$%d.%02d", c/100, c%100) },
}).Parse(`<!doctype html><html><head><meta charset="utf-8"><title>Homelab Shop</title>
<style>body{font-family:system-ui;max-width:640px;margin:40px auto;padding:0 16px}li{padding:6px 0}small{color:#777}</style></head>
<body><h1>Homelab Shop</h1><ul>{{range .Products}}<li>{{.Name}} &mdash; <b>{{price .PriceCents}}</b></li>{{end}}</ul>
<small>frontend {{.Version}} · deployed by Argo CD from Git</small></body></html>`))

type app struct {
	catalogURL string
	client     *http.Client
}

func (a *app) fetch() ([]product, error) {
	resp, err := a.client.Get(a.catalogURL + "/api/products")
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("catalog returned %d", resp.StatusCode)
	}
	var ps []product
	return ps, json.NewDecoder(resp.Body).Decode(&ps)
}

func (a *app) index(w http.ResponseWriter, _ *http.Request) {
	ps, err := a.fetch()
	if err != nil {
		slog.Error("catalog unavailable", "err", err)
		http.Error(w, "catalog unavailable", http.StatusServiceUnavailable)
		return
	}
	_ = page.Execute(w, map[string]any{"Products": ps, "Version": version})
}

func newMux(a *app) *http.ServeMux {
	m := httpx.NewMetrics("frontend")
	mux := http.NewServeMux()
	mux.Handle("/", m.Instrument("/", http.HandlerFunc(a.index)))
	mux.Handle("/metrics", m)
	httpx.Health(mux, func() error { _, err := a.fetch(); return err })
	return mux
}

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))
	url := os.Getenv("CATALOG_URL")
	if url == "" {
		url = "http://catalog:8080"
	}
	a := &app{catalogURL: url, client: &http.Client{Timeout: 2 * time.Second}}
	slog.Info("frontend starting", "catalog", url, "version", version)
	srv := &http.Server{Addr: ":8080", Handler: newMux(a), ReadHeaderTimeout: 5 * time.Second}
	if err := srv.ListenAndServe(); err != nil {
		slog.Error("server stopped", "err", err)
		os.Exit(1)
	}
}
