package main

import (
	"fmt"
	"log"
	"math/rand"
	"net/http"
	"os"
	"strconv"
	"sync"
	"time"
)

var (
	mu      sync.Mutex
	counts  = map[string]uint64{}
	buckets = []float64{0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5}
	hist    = make([]uint64, len(buckets)+1)
	sum     float64
	total   uint64
)

func observe(code int, d time.Duration) {
	mu.Lock()
	defer mu.Unlock()
	counts[strconv.Itoa(code)]++
	s := d.Seconds()
	sum += s
	total++
	for i, b := range buckets {
		if s <= b {
			hist[i]++
		}
	}
	hist[len(buckets)]++
}

type rec struct {
	http.ResponseWriter
	code int
}

func (r *rec) WriteHeader(c int) { r.code = c; r.ResponseWriter.WriteHeader(c) }

func wrap(h http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		t := time.Now()
		rc := &rec{w, 200}
		h(rc, r)
		observe(rc.code, time.Since(t))
	}
}

func main() {
	http.HandleFunc("/healthz", func(w http.ResponseWriter, r *http.Request) { fmt.Fprint(w, "ok") })
	http.HandleFunc("/", wrap(func(w http.ResponseWriter, r *http.Request) { fmt.Fprintf(w, "api ok v=%s\n", os.Getenv("VERSION")) }))
	http.HandleFunc("/work", wrap(func(w http.ResponseWriter, r *http.Request) {
		time.Sleep(time.Duration(5+rand.Intn(80)) * time.Millisecond)
		if f, _ := strconv.Atoi(r.URL.Query().Get("fail")); f > 0 && rand.Intn(100) < f {
			http.Error(w, "boom", 500)
			return
		}
		fmt.Fprintln(w, "done")
	}))
	http.HandleFunc("/metrics", func(w http.ResponseWriter, r *http.Request) {
		mu.Lock()
		defer mu.Unlock()
		fmt.Fprintln(w, "# TYPE http_requests_total counter")
		for c, v := range counts {
			fmt.Fprintf(w, "http_requests_total{code=\"%s\"} %d\n", c, v)
		}
		fmt.Fprintln(w, "# TYPE http_request_duration_seconds histogram")
		for i, b := range buckets {
			fmt.Fprintf(w, "http_request_duration_seconds_bucket{le=\"%g\"} %d\n", b, hist[i])
		}
		fmt.Fprintf(w, "http_request_duration_seconds_bucket{le=\"+Inf\"} %d\n", hist[len(buckets)])
		fmt.Fprintf(w, "http_request_duration_seconds_sum %f\nhttp_request_duration_seconds_count %d\n", sum, total)
	})
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, nil))
}
