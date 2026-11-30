package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestIndexRendersProducts(t *testing.T) {
	catalog := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write([]byte(`[{"id":1,"name":"Test PC","price_cents":12345}]`))
	}))
	defer catalog.Close()
	a := &app{catalogURL: catalog.URL, client: &http.Client{Timeout: time.Second}}
	rec := httptest.NewRecorder()
	newMux(a).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/", nil))
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), "Test PC") || !strings.Contains(rec.Body.String(), "$123.45") {
		t.Fatalf("unexpected response %d: %s", rec.Code, rec.Body.String())
	}
}

func TestCatalogDownReturns503(t *testing.T) {
	a := &app{catalogURL: "http://127.0.0.1:1", client: &http.Client{Timeout: 200 * time.Millisecond}}
	rec := httptest.NewRecorder()
	newMux(a).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/", nil))
	if rec.Code != http.StatusServiceUnavailable {
		t.Fatalf("status = %d, want 503", rec.Code)
	}
}
