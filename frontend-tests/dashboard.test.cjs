"use strict";

const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const path = require("node:path");
const { JSDOM } = require("jsdom");

const dashboardPath = require.resolve(
    "../application/static/js/dashboard.js"
);

const templatePath = path.join(
    __dirname,
    "../application/templates/dashboard.html"
);

const responses = {
    "/": {
        status: "running"
    },
    "/health": {
        status: "UP",
        timestamp: "2026-12-10T09:00:00Z"
    },
    "/ready": {
        status: "READY"
    },
    "/info": {
        application: "DevOps Pulse",
        version: "1.1.0",
        environment: "production",
        python_version: "3.12.16",
        hostname: "devops-pulse-test"
    },
    "/api/v1/status": {
        status: "operational"
    }
};

function successfulResponse(url) {
    return {
        ok: true,
        status: 200,
        json: async () => responses[url]
    };
}

async function settle() {
    await new Promise(resolve => setImmediate(resolve));
}

async function setup(t, options = {}) {
    const dom = new JSDOM(
        readFileSync(templatePath, "utf8")
    );

    const document = dom.window.document;
    const requests = [];
    const timers = new Map();
    const intervals = [];
    const chartCalls = [];

    let timerId = 0;
    let handler = options.fetch || successfulResponse;

    const context = {};

    for (const method of [
        "clearRect",
        "beginPath",
        "moveTo",
        "lineTo",
        "stroke",
        "fillText",
        "arc",
        "fill"
    ]) {
        context[method] = (...args) => {
            chartCalls.push({ method, args });
        };
    }

    document.getElementById("latency-chart").getContext =
        () => options.noCanvas ? null : context;

    t.mock.method(globalThis, "setTimeout", (fn, delay) => {
        const id = ++timerId;
        timers.set(id, { fn, delay });
        return id;
    });

    t.mock.method(globalThis, "clearTimeout", id => {
        timers.delete(id);
    });

    t.mock.method(globalThis, "setInterval", (fn, delay) => {
        intervals.push({ fn, delay });
        return intervals.length;
    });

    t.mock.method(globalThis, "fetch", async (url, config) => {
        requests.push({ url, config });
        return handler(url, config);
    });

    const originalDocument = Object.getOwnPropertyDescriptor(
        globalThis,
        "document"
    );

    Object.defineProperty(globalThis, "document", {
        value: document,
        configurable: true,
        writable: true
    });

    t.after(() => {
        delete require.cache[dashboardPath];

        if (originalDocument) {
            Object.defineProperty(
                globalThis,
                "document",
                originalDocument
            );
        } else {
            delete globalThis.document;
        }

        t.mock.restoreAll();
        dom.window.close();
    });

    delete require.cache[dashboardPath];
    require(dashboardPath);

    await settle();

    return {
        document,
        requests,
        timers,
        intervals,
        chartCalls,

        text(id) {
            return document.getElementById(id).textContent;
        },

        setFetch(fn) {
            handler = fn;
        },

        async refresh() {
            document.getElementById("refresh-button").click();
            await settle();
        }
    };
}

test("Successful APIs update dashboard metrics", async t => {
    const app = await setup(t);

    assert.equal(app.requests.length, 5);
    assert.equal(app.text("health-value"), "UP");
    assert.equal(app.text("readiness-value"), "READY");
    assert.equal(app.text("environment-value"), "production");
    assert.equal(app.text("application-name"), "DevOps Pulse");
    assert.equal(app.text("application-version"), "1.1.0");
    assert.equal(app.text("python-version"), "3.12.16");
    assert.equal(app.text("pod-hostname"), "devops-pulse-test");
    assert.equal(app.text("operational-value"), "Operational");
    assert.equal(app.text("successful-checks"), "5");
    assert.equal(app.text("failed-checks"), "0");
    assert.equal(app.text("success-rate"), "100.0%");
    assert.equal(
        app.text("overall-status"),
        "All Systems Operational"
    );

    assert.equal(
        app.document.querySelectorAll("#endpoint-results tr").length,
        5
    );

    assert.equal(
        app.document.querySelectorAll(
            "#endpoint-results .status.success"
        ).length,
        5
    );

    for (const request of app.requests) {
        assert.equal(request.config.method, "GET");
        assert.equal(request.config.cache, "no-store");
        assert.equal(
            request.config.headers.Accept,
            "application/json"
        );
    }

    assert.equal(app.timers.size, 0);
});

test("HTTP 500 health failure is displayed", async t => {
    const app = await setup(t, {
        fetch: url => url === "/health"
            ? {
                ok: false,
                status: 500,
                json: async () => ({ error: "Internal error" })
            }
            : successfulResponse(url)
    });

    assert.equal(app.text("health-value"), "DOWN");
    assert.equal(app.text("latency-value"), "--");
    assert.equal(app.text("successful-checks"), "4");
    assert.equal(app.text("failed-checks"), "1");
    assert.equal(app.text("success-rate"), "80.0%");
    assert.equal(app.text("overall-status"), "API Check Failure");
    assert.match(app.text("endpoint-results"), /500/);
    assert.match(
        app.text("chart-summary"),
        /Waiting for successful measurements/
    );
});

test("Network failures are handled safely", async t => {
    const app = await setup(t, {
        fetch: async () => {
            throw new Error("Network unavailable");
        }
    });

    assert.equal(app.text("health-value"), "DOWN");
    assert.equal(app.text("readiness-value"), "NOT READY");
    assert.equal(app.text("operational-value"), "Unavailable");
    assert.equal(app.text("application-name"), "--");
    assert.equal(app.text("successful-checks"), "0");
    assert.equal(app.text("failed-checks"), "5");
    assert.equal(app.text("success-rate"), "0.0%");
    assert.match(app.text("endpoint-results"), /Unavailable/);
    assert.equal(app.timers.size, 0);
});

test("Invalid JSON is treated as API failure", async t => {
    const app = await setup(t, {
        fetch: url => url === "/health"
            ? {
                ok: true,
                status: 200,
                json: async () => {
                    throw new SyntaxError("Invalid JSON");
                }
            }
            : successfulResponse(url)
    });

    assert.equal(app.text("health-value"), "DOWN");
    assert.equal(app.text("failed-checks"), "1");
});

test("Unexpected API status is rejected", async t => {
    const app = await setup(t, {
        fetch: url => url === "/ready"
            ? {
                ok: true,
                status: 200,
                json: async () => ({ status: "NOT_READY" })
            }
            : successfulResponse(url)
    });

    assert.equal(app.text("readiness-value"), "NOT READY");
    assert.equal(app.text("failed-checks"), "1");
});

test("Request timeout aborts pending requests", async t => {
    const app = await setup(t, {
        fetch: (url, config) => new Promise((resolve, reject) => {
            config.signal.addEventListener("abort", () => {
                reject(new Error("Request aborted"));
            }, { once: true });
        })
    });

    assert.equal(app.timers.size, 5);

    for (const timer of [...app.timers.values()]) {
        assert.equal(timer.delay, 8000);
        timer.fn();
    }

    await settle();

    assert.equal(app.text("failed-checks"), "5");
    assert.equal(app.text("health-value"), "DOWN");
    assert.equal(app.timers.size, 0);

    for (const request of app.requests) {
        assert.equal(request.config.signal.aborted, true);
    }
});

test("Manual refresh updates session counters", async t => {
    const app = await setup(t);

    await app.refresh();

    assert.equal(app.requests.length, 10);
    assert.equal(app.text("successful-checks"), "10");
    assert.equal(app.text("refresh-button"), "Refresh Now");
    assert.equal(
        app.document.getElementById("refresh-button").disabled,
        false
    );
});

test("Automatic refresh uses a 15-second interval", async t => {
    const app = await setup(t);

    assert.equal(app.intervals.length, 1);
    assert.equal(app.intervals[0].delay, 15000);

    app.intervals[0].fn();
    await settle();

    assert.equal(app.requests.length, 10);
    assert.equal(app.text("successful-checks"), "10");
});

test("Concurrent refresh requests are prevented", async t => {
    const pending = [];

    const app = await setup(t, {
        fetch: url => new Promise(resolve => {
            pending.push(() => resolve(successfulResponse(url)));
        })
    });

    assert.equal(app.requests.length, 5);

    app.intervals[0].fn();
    await settle();

    assert.equal(app.requests.length, 5);
    assert.equal(
        app.document.getElementById("refresh-button").disabled,
        true
    );

    pending.forEach(resolve => resolve());
    await settle();

    assert.equal(app.text("successful-checks"), "5");
    assert.equal(
        app.document.getElementById("refresh-button").disabled,
        false
    );
});

test("Latency chart retains only 30 samples", async t => {
    const app = await setup(t);

    for (let index = 0; index < 35; index++) {
        await app.refresh();
    }

    assert.match(app.text("chart-summary"), /Samples: 30/);

    assert.ok(
        app.chartCalls.some(call => call.method === "arc")
    );

    assert.ok(
        app.chartCalls.some(call => call.method === "stroke")
    );

    assert.equal(app.text("successful-checks"), "180");
});

test("Unavailable canvas context does not break monitoring", async t => {
    const app = await setup(t, { noCanvas: true });

    assert.equal(
        app.text("overall-status"),
        "All Systems Operational"
    );

    assert.equal(app.text("successful-checks"), "5");
});

test("Missing optional runtime fields use fallback values", async t => {
    const app = await setup(t, {
        fetch: url => url === "/info"
            ? {
                ok: true,
                status: 200,
                json: async () => ({
                    application: "DevOps Pulse",
                    version: "1.1.0"
                })
            }
            : successfulResponse(url)
    });

    assert.equal(app.text("environment-value"), "--");
    assert.equal(app.text("python-version"), "--");
    assert.equal(app.text("pod-hostname"), "--");
    assert.equal(app.text("application-version"), "1.1.0");
});

test("Dashboard rendering errors are handled", async t => {
    const app = await setup(t);

    app.document.getElementById("endpoint-results").remove();

    await app.refresh();

    assert.equal(app.text("overall-status"), "Monitoring Error");
    assert.equal(app.text("refresh-button"), "Refresh Now");

    assert.equal(
        app.document.getElementById("refresh-button").disabled,
        false
    );
});

test("Rejected refresh promise is handled", async t => {
    const app = await setup(t);

    app.document.getElementById("refresh-button").remove();

    app.intervals[0].fn();
    await settle();

    assert.equal(app.text("overall-status"), "Monitoring Error");
});
