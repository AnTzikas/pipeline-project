package main

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/prometheus/client_golang/prometheus/testutil"
)

func TestHealthzHandler(t *testing.T) {
	req := httptest.NewRequest(http.MethodGet, "/healthz", nil)
	rec := httptest.NewRecorder()

	healthzHandler(rec, req)

	if rec.Code != http.StatusOK {
		t.Errorf("expected status %d, got %d", http.StatusOK, rec.Code)
	}
}

// Tests the actual instrumentation: a request through instrument() should
// bump http_requests_total for the matching {method,path,status} labels.
func TestInstrumentRecordsRequest(t *testing.T) {
	handler := instrument("/work", workHandler)
	req := httptest.NewRequest(http.MethodGet, "/work", nil)
	rec := httptest.NewRecorder()

	before := testutil.ToFloat64(httpRequestsTotal.WithLabelValues("GET", "/work", "200"))
	handler(rec, req)
	after := testutil.ToFloat64(httpRequestsTotal.WithLabelValues("GET", "/work", "200"))

	if rec.Code != http.StatusOK {
		t.Errorf("expected status %d, got %d", http.StatusOK, rec.Code)
	}
	if after-before != 1 {
		t.Errorf("expected http_requests_total{method=GET,path=/work,status=200} +1, got %v", after-before)
	}
}
