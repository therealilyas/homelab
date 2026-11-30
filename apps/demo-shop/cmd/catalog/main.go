// catalog serves the product list as JSON.
package main

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"os"
	"time"

	"github.com/therealilyas/homelab/apps/demo-shop/internal/httpx"
)

var version = "dev"

type Product struct {
	ID         int    `json:"id"`
	Name       string `json:"name"`
	PriceCents int    `json:"price_cents"`
}

var products = []Product{
	{1, "Mini PC (Ryzen 5)", 29900},
	{2, "32 GB DDR4 SO-DIMM kit", 5000},
	{3, "2 TB NVMe SSD", 11000},
	{4, "UPS 600VA", 6500},
}

func productsHandler(w http.ResponseWriter, _ *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(products)
}

func newMux() *http.ServeMux {
	m := httpx.NewMetrics("catalog")
	mux := http.NewServeMux()
	mux.Handle("/api/products", m.Instrument("/api/products", http.HandlerFunc(productsHandler)))
	mux.HandleFunc("/version", func(w http.ResponseWriter, _ *http.Request) { _, _ = w.Write([]byte(version)) })
	mux.Handle("/metrics", m)
	httpx.Health(mux, nil)
	return mux
}

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))
	addr := ":8080"
	slog.Info("catalog starting", "addr", addr, "version", version)
	srv := &http.Server{Addr: addr, Handler: newMux(), ReadHeaderTimeout: 5 * time.Second}
	if err := srv.ListenAndServe(); err != nil {
		slog.Error("server stopped", "err", err)
		os.Exit(1)
	}
}
