"use strict";

const REFRESH_INTERVAL = 15000;
const REQUEST_TIMEOUT = 8000;
const MAX_HISTORY = 30;

const endpoints = [
    {
        path: "/",
        purpose: "Application homepage",
        validate: data => data.status === "running"
    },
    {
        path: "/health",
        purpose: "Liveness check",
        validate: data => data.status === "UP"
    },
    {
        path: "/ready",
        purpose: "Readiness check",
        validate: data => data.status === "READY"
    },
    {
        path: "/info",
        purpose: "Runtime information",
        validate: data => Boolean(data.application && data.version)
    },
    {
        path: "/api/v1/status",
        purpose: "Operational status",
        validate: data => data.status === "operational"
    }
];

const latencyHistory = [];

let successfulChecks = 0;
let failedChecks = 0;
let refreshInProgress = false;

function setText(id, value) {
    document.getElementById(id).textContent = value;
}

function setIndicator(id, value, state) {
    const element = document.getElementById(id);

    element.textContent = value;
    element.classList.remove("success", "danger", "pending");
    element.classList.add(state);
}

async function checkEndpoint(endpoint) {
    const controller = new AbortController();

    const timeout = setTimeout(
        () => controller.abort(),
        REQUEST_TIMEOUT
    );

    const start = performance.now();

    try {
        const response = await fetch(endpoint.path, {
            method: "GET",
            cache: "no-store",
            signal: controller.signal,
            headers: {
                "Accept": "application/json"
            }
        });

        let data = null;

        try {
            data = await response.json();
        } catch {
            data = null;
        }

        const latency = Math.round(performance.now() - start);

        return {
            ...endpoint,
            status: response.status,
            latency,
            data,
            success: response.ok &&
                     data !== null &&
                     endpoint.validate(data)
        };

    } catch {
        return {
            ...endpoint,
            status: null,
            latency: Math.round(performance.now() - start),
            data: null,
            success: false
        };

    } finally {
        clearTimeout(timeout);
    }
}

function renderEndpointTable(results) {
    const tbody = document.getElementById("endpoint-results");

    tbody.replaceChildren();

    results.forEach(result => {
        const row = document.createElement("tr");

        const values = [
            "GET",
            result.path,
            result.purpose,
            result.status ?? "Unavailable",
            `${result.latency} ms`
        ];

        values.forEach(value => {
            const cell = document.createElement("td");

            cell.textContent = value;
            row.appendChild(cell);
        });

        const resultCell = document.createElement("td");
        const indicator = document.createElement("span");

        indicator.className = result.success
            ? "status success"
            : "status danger";

        indicator.textContent = result.success
            ? "Passed"
            : "Failed";

        resultCell.appendChild(indicator);
        row.appendChild(resultCell);
        tbody.appendChild(row);
    });
}

function updateRuntime(results) {
    const health = results.find(item => item.path === "/health");
    const ready = results.find(item => item.path === "/ready");
    const info = results.find(item => item.path === "/info");
    const status = results.find(
        item => item.path === "/api/v1/status"
    );

    setIndicator(
        "health-value",
        health.success ? "UP" : "DOWN",
        health.success ? "success" : "danger"
    );

    setIndicator(
        "readiness-value",
        ready.success ? "READY" : "NOT READY",
        ready.success ? "success" : "danger"
    );

    setText(
        "latency-value",
        health.success ? `${health.latency} ms` : "--"
    );

    setText(
        "environment-value",
        info.success ? info.data.environment ?? "--" : "--"
    );

    setText(
        "application-name",
        info.success ? info.data.application : "--"
    );

    setText(
        "application-version",
        info.success ? info.data.version : "--"
    );

    setText(
        "python-version",
        info.success ? info.data.python_version ?? "--" : "--"
    );

    setText(
        "pod-hostname",
        info.success ? info.data.hostname ?? "--" : "--"
    );

    setText(
        "health-timestamp",
        health.success ? health.data.timestamp ?? "--" : "--"
    );

    setIndicator(
        "operational-value",
        status.success ? "Operational" : "Unavailable",
        status.success ? "success" : "danger"
    );

    if (health.success) {
        latencyHistory.push(health.latency);

        if (latencyHistory.length > MAX_HISTORY) {
            latencyHistory.shift();
        }
    }
}

function updateSession(results) {
    results.forEach(result => {
        if (result.success) {
            successfulChecks++;
        } else {
            failedChecks++;
        }
    });

    const total = successfulChecks + failedChecks;

    const rate = total > 0
        ? ((successfulChecks / total) * 100).toFixed(1)
        : "0.0";

    setText("successful-checks", successfulChecks);
    setText("failed-checks", failedChecks);
    setText("success-rate", `${rate}%`);

    const allHealthy = results.every(result => result.success);

    setIndicator(
        "overall-status",
        allHealthy ? "All Systems Operational" : "API Check Failure",
        allHealthy ? "success" : "danger"
    );
}

function drawLatencyChart() {
    const canvas = document.getElementById("latency-chart");
    const context = canvas.getContext("2d");

    if (!context) {
        return;
    }

    const width = canvas.width;
    const height = canvas.height;

    const padding = {
        top: 20,
        right: 20,
        bottom: 30,
        left: 55
    };

    const chartWidth = width - padding.left - padding.right;
    const chartHeight = height - padding.top - padding.bottom;

    context.clearRect(0, 0, width, height);

    const maximum = Math.max(
        100,
        Math.ceil(Math.max(0, ...latencyHistory) / 100) * 100
    );

    context.font = "12px system-ui";
    context.lineWidth = 1;

    for (let index = 0; index <= 4; index++) {
        const y = padding.top + (chartHeight / 4) * index;

        const label = Math.round(
            maximum - (maximum / 4) * index
        );

        context.strokeStyle = "#26364d";
        context.beginPath();
        context.moveTo(padding.left, y);
        context.lineTo(width - padding.right, y);
        context.stroke();

        context.fillStyle = "#94a3b8";
        context.fillText(`${label}`, 8, y + 4);
    }

    if (latencyHistory.length === 0) {
        setText("chart-summary", "Waiting for successful measurements.");
        return;
    }

    const points = latencyHistory.map((value, index) => ({
        x: padding.left +
           (index / Math.max(1, latencyHistory.length - 1)) *
           chartWidth,
        y: padding.top +
           chartHeight -
           (value / maximum) * chartHeight
    }));

    context.strokeStyle = "#38bdf8";
    context.lineWidth = 2.5;
    context.beginPath();

    points.forEach((point, index) => {
        if (index === 0) {
            context.moveTo(point.x, point.y);
        } else {
            context.lineTo(point.x, point.y);
        }
    });

    context.stroke();

    points.forEach(point => {
        context.beginPath();
        context.arc(point.x, point.y, 3, 0, Math.PI * 2);
        context.fillStyle = "#38bdf8";
        context.fill();
    });

    const average = Math.round(
        latencyHistory.reduce((sum, value) => sum + value, 0) /
        latencyHistory.length
    );

    const minimum = Math.min(...latencyHistory);
    const peak = Math.max(...latencyHistory);

    setText(
        "chart-summary",
        `Samples: ${latencyHistory.length} | ` +
        `Average: ${average} ms | ` +
        `Min: ${minimum} ms | Max: ${peak} ms`
    );
}

async function refreshDashboard() {
    if (refreshInProgress) {
        return;
    }

    refreshInProgress = true;

    const button = document.getElementById("refresh-button");

    button.disabled = true;
    button.textContent = "Refreshing...";

    try {
        const results = await Promise.all(
            endpoints.map(checkEndpoint)
        );

        renderEndpointTable(results);
        updateRuntime(results);
        updateSession(results);
        drawLatencyChart();

        setText(
            "last-updated",
            new Date().toLocaleString()
        );

    } catch {
        setIndicator(
            "overall-status",
            "Monitoring Error",
            "danger"
        );

    } finally {
        refreshInProgress = false;
        button.disabled = false;
        button.textContent = "Refresh Now";
    }
}

function triggerRefresh() {
    refreshDashboard().catch(() => {
        setIndicator(
            "overall-status",
            "Monitoring Error",
            "danger"
        );
    });
}

document.getElementById("refresh-button")
    .addEventListener("click", triggerRefresh);

triggerRefresh();

setInterval(triggerRefresh, REFRESH_INTERVAL);
