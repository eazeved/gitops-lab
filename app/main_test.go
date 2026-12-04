package main

import (
	"testing"
	"time"
)

func TestObserve(t *testing.T) {
	observe(200, 10*time.Millisecond)
	if total != 1 || counts["200"] != 1 {
		t.Fatal("metrics not recorded")
	}
}
