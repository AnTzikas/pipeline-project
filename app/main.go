package main

import (
	"fmt"
	"log"
	"net/http"
	"sync/atomic"
)

var version = "dev"
var workCounter atomic.Int64

func healthzHandler(w http.ResponseWriter, r *http.Request) {

	w.WriteHeader(http.StatusOK)
	w.Write([]byte("ok."))
}

func versionHandler(w http.ResponseWriter, r *http.Request) {
	w.Write([]byte(version))
}

func workHandler(w http.ResponseWriter, r *http.Request) {
	workCounter.Add(1)

	counter := 0
	for i := 0; i < 5; i++ {
		counter += i
	}

	w.Write([]byte("work done"))
}

func metricsHandler(w http.ResponseWriter, r *http.Request) {
	var workTotal = workCounter.Load()

	fmt.Fprint(w, "# HELP work_requests_total Total number of /work requests handled\n")
	fmt.Fprint(w, "# TYPE work_requests_total counter\n")
	fmt.Fprintf(w, "work_requests_total %d\n", workTotal)
}

func main() {

	const addr = ":8080"
	log.Printf("Starting server on: %s\n", addr)

	http.HandleFunc("/healthz", healthzHandler)

	http.HandleFunc("/version", versionHandler)

	http.HandleFunc("/work", workHandler)

	http.HandleFunc("/metrics", metricsHandler)

	log.Fatal(http.ListenAndServe(addr, nil))
}
