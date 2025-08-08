package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"
)

func fixedClock() time.Time { return time.Date(2025, 7, 1, 21, 2, 3, 0, time.UTC) }

func request(h http.Handler, method, path string) *httptest.ResponseRecorder {
	rr := httptest.NewRecorder()
	h.ServeHTTP(rr, httptest.NewRequest(method, path, nil))
	return rr
}

func TestMoscowTime(t *testing.T) {
	app := newHandler(fixedClock)
	page := request(app, "GET", "/")
	if page.Code != 200 || !strings.Contains(page.Body.String(), "<time>00:02:03</time>") || !strings.Contains(page.Body.String(), "<h1>Moscow time</h1>") {
		t.Fatal(page)
	}
	api := request(app, "GET", "/api/time")
	var data map[string]string
	if err := json.Unmarshal(api.Body.Bytes(), &data); err != nil || data["time"] != "00:02:03" || data["timezone"] != "Europe/Moscow" || data["service"] != "go" {
		t.Fatal(api)
	}
}

func TestOnlyHomeGetCounts(t *testing.T) {
	app := newHandler(fixedClock)
	for _, tc := range []struct {
		method, path string
		code         int
	}{
		{"HEAD", "/", 200}, {"GET", "/healthz", 200}, {"GET", "/api/time", 200},
		{"GET", "/assets/clock.css", 200}, {"GET", "/assets/clock.js", 200}, {"GET", "/assets/moscow.svg", 200},
		{"GET", "/unknown", 404}, {"POST", "/", 405},
	} {
		if rr := request(app, tc.method, tc.path); rr.Code != tc.code {
			t.Errorf("%s %s: got %d", tc.method, tc.path, rr.Code)
		}
	}
	checkCount(t, app, "0")
}

func TestConcurrentRequests(t *testing.T) {
	app := newHandler(fixedClock)
	var wg sync.WaitGroup
	for range 40 {
		wg.Add(1)
		go func() { defer wg.Done(); request(app, "GET", "/") }()
	}
	wg.Wait()
	checkCount(t, app, "40")
}

func checkCount(t *testing.T, app http.Handler, want string) {
	t.Helper()
	if metrics := request(app, "GET", "/metrics").Body.String(); !strings.Contains(metrics, "\napp_requests_total "+want+"\n") {
		t.Fatal(metrics)
	}
}
