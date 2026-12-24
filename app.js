
const parkingData = {
    total: 500,
    occupied: 325,
    version: "1.0.0"
};

function updateDashboard() {
    const available = parkingData.total - parkingData.occupied;

    const occupancy = Math.round(
        (parkingData.occupied / parkingData.total) * 100
    );

    document.getElementById("totalSpaces").textContent =
        parkingData.total;

    document.getElementById("occupiedSpaces").textContent =
        parkingData.occupied;

    document.getElementById("availableSpaces").textContent =
        available;

    document.getElementById("occupancyRate").textContent =
        occupancy + "%";

    document.getElementById("occupancyBar").style.width =
        occupancy + "%";

    document.querySelector(".progress-labels").innerHTML =
        `<span>Occupied: ${occupancy}%</span>
         <span>Available: ${100 - occupancy}%</span>`;

    document.getElementById("appVersion").textContent =
        parkingData.version;
}

async function checkApplicationHealth() {
    const status = document.getElementById("healthStatus");
    const dot = document.getElementById("statusDot");

    try {
        const response = await fetch(
            "./health.json?time=" + Date.now()
        );

        if (!response.ok) {
            throw new Error("Health check failed");
        }

        const health = await response.json();

        if (health.status !== "healthy") {
            throw new Error("Application unhealthy");
        }

        status.textContent = "Application Healthy";
        dot.style.background = "#22c55e";

    } catch (error) {
        status.textContent = "Health Check Failed";
        dot.style.background = "#ef4444";

        console.error("Health check error:", error);
    }
}

updateDashboard();
checkApplicationHealth();

