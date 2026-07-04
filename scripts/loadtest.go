package main

import (
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"sort"
	"sync"
	"sync/atomic"
	"time"
)

func main() {
	url := flag.String("url", "http://localhost:8080/work", "target URL")
	n := flag.Int("n", 10000, "Total number of requests")
	concurrency := flag.Int("c", 50, "number of concurrent workers")
	p95ThresholdMs := flag.Int("p95-ms", 200, "max acceptable p95 latency in milliseconds")
	flag.Parse()

	fmt.Printf("Load testing %s: %d requests, concurrency %d\n", *url, *n, *concurrency)

	client := &http.Client{
		Transport: &http.Transport{
			MaxIdleConns:        *concurrency,
			MaxIdleConnsPerHost: *concurrency,
			IdleConnTimeout:     90 * time.Second,
		},
	}

	jobs := make(chan int, *n)
	for i := 0; i < *n; i++ {
		jobs <- i
	}
	close(jobs)

	results := make([]time.Duration, *n)
	var errCount atomic.Int64

	var wg sync.WaitGroup
	start := time.Now()

	for w := 0; w < *concurrency; w++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for idx := range jobs {
				dur, err := doRequest(client, *url)
				if err != nil {
					errCount.Add(1)
					continue
				}
				results[idx] = dur
			}
		}()
	}

	wg.Wait()
	elapsed := time.Since(start)

	fmt.Printf("Done: %d requests in %s, %d errors\n", *n, elapsed, errCount.Load())

	sort.Slice(results, func(i, j int) bool {
		return results[i] < results[j]
	})

	p50 := results[int(0.50*float64(len(results)-1))]
	p95 := results[int(0.95*float64(len(results)-1))]
	p99 := results[int(0.99*float64(len(results)-1))]
	throughput := float64(*n) / elapsed.Seconds()

	fmt.Printf("p50=%s p95=%s p99=%s throughput=%.1f req/s\n", p50, p95, p99, throughput)

	if errCount.Load() > 0 {
		fmt.Printf("FAIL: %d requests errored\n", errCount.Load())
		os.Exit(1)
	}

	if p95.Milliseconds() > int64(*p95ThresholdMs) {
		fmt.Printf("FAIL: p95 latency %s exceeds threshold %dms\n", p95, *p95ThresholdMs)
		os.Exit(1)
	}

	fmt.Println("PASS")
	os.Exit(0)
}

func doRequest(client *http.Client, url string) (time.Duration, error) {
	start := time.Now()
	resp, err := client.Get(url)
	if err != nil {
		return 0, err
	}
	defer resp.Body.Close()

	io.Copy(io.Discard, resp.Body)

	if resp.StatusCode != http.StatusOK {
		return 0, fmt.Errorf("unexpected status: %d", resp.StatusCode)
	}

	return time.Since(start), nil
}
