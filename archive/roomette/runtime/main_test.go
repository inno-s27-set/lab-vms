package main

import (
	"net/http/httptest"
	"path"
	"strings"
	"sync/atomic"
	"testing"
)

func TestInitramfsDirectories(t *testing.T) {
	files, err := guestFiles("test-token")
	if err != nil {
		t.Fatal(err)
	}
	for name := range files {
		for parent := path.Dir(strings.TrimSuffix(name, "/")); parent != "."; parent = path.Dir(parent) {
			if _, exists := files[parent+"/"]; !exists {
				t.Fatalf("missing parent %s for %s", parent, name)
			}
		}
	}
}

func TestPrivateLifecycle(t *testing.T) {
	var stopping atomic.Bool
	ready := make(chan string, 1)
	handler := control([]byte(`{"publicKey":"example"}`), "test-token", &stopping, ready)
	request := func(method, path, body, token string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		req.Header.Set("Authorization", "Bearer "+token)
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, req)
		return response
	}
	for _, path := range []string{"/instance", "/ready", "/command"} {
		if response := request("GET", path, "", "wrong"); response.Code != 401 || strings.Contains(response.Body.String(), "publicKey") {
			t.Fatalf("unauthenticated %s: %v", path, response)
		}
	}
	if response := request("GET", "/instance", "", "test-token"); response.Code != 200 || !strings.Contains(response.Body.String(), "publicKey") {
		t.Fatalf("provisioning response: %v", response)
	}
	if response := request("POST", "/ready", "bad", "test-token"); response.Code != 400 {
		t.Fatal("accepted malformed readiness")
	}
	request("POST", "/ready", "ssh-ed25519 AAAA guest", "test-token")
	select {
	case key := <-ready:
		if key != "ssh-ed25519 AAAA guest" {
			t.Fatal(key)
		}
	default:
		t.Fatal("missing readiness notification")
	}
	if response := request("GET", "/command", "", "test-token"); response.Body.String() != "" {
		t.Fatal("poweroff requested before interrupt")
	}
	stopping.Store(true)
	if response := request("GET", "/command", "", "test-token"); response.Body.String() != "poweroff" {
		t.Fatal("missing clean poweroff command")
	}
}
