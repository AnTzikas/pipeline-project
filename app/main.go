package main

import (
	"fmt"
	"log"
	"net/http"
	"os"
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

	fmt.Fprintf(w, "# HELP work_requests_total Total number of /work requests handled\n")
	fmt.Fprintf(w, "# TYPE work_requests_total counter\n")
	fmt.Fprintf(w, "work_requests_total %d\n", workTotal)
}

func main() {

	port, ok := os.LookupEnv("PORT")
	if !ok {
		port = "8080"
	}

	addr := fmt.Sprintf(":%s", port)
	log.Printf("Starting the server on: %s\n", addr)

	http.HandleFunc("/healthz", healthzHandler)

	http.HandleFunc("/version", versionHandler)

	http.HandleFunc("/work", workHandler)

	http.HandleFunc("/metrics", metricsHandler)

	log.Fatal(http.ListenAndServe(addr, nil))
}
