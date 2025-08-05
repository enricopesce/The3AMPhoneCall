#!/bin/bash
exec > >(tee /var/log/healthcare-setup.log) 2>&1

echo "Starting Healthcare Patient Monitor setup..."
echo "Region: ${region}"
echo "Environment: ${environment_suffix}"

# System updates and dependencies
yum update -y
yum install -y python3 python3-pip

# Python dependencies
pip3 install flask

# Get instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/opc/v1/instance/id)
INSTANCE_REGION=$(curl -s http://169.254.169.254/opc/v1/instance/region)

echo "Instance ID: $INSTANCE_ID"
echo "Instance Region: $INSTANCE_REGION"

# Create application directory
mkdir -p /opt/patient-monitor/templates
cd /opt/patient-monitor

# Healthcare Patient Monitor Application
cat > patient-monitor.py << 'PYEOF'
from flask import Flask, render_template, jsonify
import sqlite3, datetime, random, os

app = Flask(__name__)

REGION = os.environ.get('OCI_REGION', '${region}')
ENVIRONMENT = os.environ.get('ENVIRONMENT_SUFFIX', '${environment_suffix}')
INSTANCE_ID = os.environ.get('INSTANCE_ID', 'unknown')

def init_db():
    conn = sqlite3.connect('patient_monitor.db')
    c = conn.cursor()
    c.execute('''CREATE TABLE IF NOT EXISTS patients
                 (id INTEGER PRIMARY KEY, name TEXT, heart_rate INTEGER, 
                  blood_pressure TEXT, temperature REAL, status TEXT, 
                  last_update TIMESTAMP, region TEXT)''')
    
    c.execute("SELECT COUNT(*) FROM patients")
    if c.fetchone()[0] == 0:
        sample_patients = [
            ('John Doe', 72, '120/80', 98.6, 'Stable'),
            ('Jane Smith', 85, '130/85', 99.1, 'Monitoring'),
            ('Bob Johnson', 68, '115/75', 98.4, 'Stable'),
            ('Alice Brown', 78, '125/82', 98.8, 'Stable')
        ]
        for patient in sample_patients:
            c.execute("INSERT INTO patients (name, heart_rate, blood_pressure, temperature, status, last_update, region) VALUES (?, ?, ?, ?, ?, ?, ?)",
                     (*patient, datetime.datetime.now(), REGION))
    
    conn.commit()
    conn.close()

@app.route('/')
def dashboard():
    return render_template('dashboard.html')

@app.route('/api/patients')
def get_patients():
    conn = sqlite3.connect('patient_monitor.db')
    c = conn.cursor()
    c.execute("SELECT * FROM patients ORDER BY last_update DESC")
    patients = []
    for row in c.fetchall():
        patients.append({
            'id': row[0], 'name': row[1], 'heart_rate': row[2],
            'blood_pressure': row[3], 'temperature': row[4],
            'status': row[5], 'last_update': row[6], 'region': row[7] or REGION
        })
    conn.close()
    return jsonify(patients)

@app.route('/api/simulate_vitals')
def simulate_vitals():
    conn = sqlite3.connect('patient_monitor.db')
    c = conn.cursor()
    c.execute("SELECT id, heart_rate, temperature FROM patients")
    
    for row in c.fetchall():
        patient_id, current_hr, current_temp = row
        new_hr = max(60, min(100, current_hr + random.randint(-5, 5)))
        new_temp = round(max(97.0, min(101.0, current_temp + random.uniform(-0.3, 0.3))), 1)
        
        status = 'Stable'
        if new_hr > 90 or new_temp > 99.5:
            status = 'Monitoring'
        if new_hr > 95 or new_temp > 100.0:
            status = 'Alert'
            
        c.execute("UPDATE patients SET heart_rate=?, temperature=?, status=?, last_update=?, region=? WHERE id=?",
                 (new_hr, new_temp, status, datetime.datetime.now(), REGION, patient_id))
    
    conn.commit()
    conn.close()
    return jsonify({'status': 'updated', 'region': REGION})

@app.route('/health')
def health_check():
    try:
        conn = sqlite3.connect('patient_monitor.db')
        c = conn.cursor()
        c.execute("SELECT COUNT(*) FROM patients")
        patient_count = c.fetchone()[0]
        conn.close()
        
        return jsonify({
            'status': 'healthy',
            'timestamp': datetime.datetime.now().isoformat(),
            'region': REGION,
            'instance_id': INSTANCE_ID,
            'environment': ENVIRONMENT,
            'patient_count': patient_count,
            'service': 'OCI Full Stack Disaster Recovery'
        })
    except Exception as e:
        return jsonify({
            'status': 'unhealthy',
            'error': str(e),
            'region': REGION
        }), 500

if __name__ == '__main__':
    init_db()
    app.run(host='0.0.0.0', port=5000, debug=False)
PYEOF

# Simple Dashboard
cat > templates/dashboard.html << 'HTMLEOF'
<!DOCTYPE html>
<html>
<head>
    <title>Healthcare Patient Monitor - OCI Full Stack DR</title>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
        body { font-family: Arial, sans-serif; margin: 0; padding: 20px; background: #f0f2f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        .header { background: #2c5282; color: white; padding: 20px; text-align: center; border-radius: 10px 10px 0 0; }
        .status-bar { background: #4a5568; color: white; padding: 10px 20px; display: flex; justify-content: space-between; }
        .patients-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); gap: 20px; padding: 20px; }
        .patient-card { border: 2px solid #e2e8f0; border-radius: 8px; padding: 20px; }
        .patient-card.stable { border-color: #48bb78; background: #f0fff4; }
        .patient-card.monitoring { border-color: #ed8936; background: #fffaf0; }
        .patient-card.alert { border-color: #f56565; background: #fffafa; }
        .patient-name { font-size: 1.2em; font-weight: bold; margin-bottom: 10px; }
        .vital-signs { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
        .vital { text-align: center; padding: 10px; background: rgba(255,255,255,0.8); border-radius: 5px; }
        .vital-label { font-size: 0.8em; color: #666; margin-bottom: 5px; }
        .vital-value { font-size: 1.1em; font-weight: bold; }
        .status { text-align: center; padding: 8px; border-radius: 20px; margin-top: 15px; font-weight: bold; color: white; }
        .status.stable { background: #48bb78; }
        .status.monitoring { background: #ed8936; }
        .status.alert { background: #f56565; }
        .region-badge { font-size: 0.8em; background: #4a5568; color: white; padding: 2px 6px; border-radius: 10px; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🏥 Healthcare Patient Monitor</h1>
            <p>🛡️ Powered by OCI Full Stack Disaster Recovery</p>
        </div>
        
        <div class="status-bar">
            <span>🟢 System Online</span>
            <span id="region-info">Loading...</span>
            <span id="last-update">--:--:--</span>
        </div>
        
        <div class="patients-grid" id="patients-grid">
            <!-- Patient cards loaded here -->
        </div>
    </div>

    <script>
        function loadPatients() {
            fetch('/api/patients')
                .then(response => response.json())
                .then(patients => {
                    const grid = document.getElementById('patients-grid');
                    grid.innerHTML = '';
                    
                    patients.forEach(patient => {
                        const card = document.createElement('div');
                        card.className = 'patient-card ' + patient.status.toLowerCase();
                        card.innerHTML = 
                            '<div class="patient-name">' + patient.name + ' <span class="region-badge">' + (patient.region || 'Unknown') + '</span></div>' +
                            '<div class="vital-signs">' +
                                '<div class="vital"><div class="vital-label">Heart Rate</div><div class="vital-value">' + patient.heart_rate + ' BPM</div></div>' +
                                '<div class="vital"><div class="vital-label">Blood Pressure</div><div class="vital-value">' + patient.blood_pressure + '</div></div>' +
                                '<div class="vital"><div class="vital-label">Temperature</div><div class="vital-value">' + patient.temperature + '°F</div></div>' +
                                '<div class="vital"><div class="vital-label">Last Update</div><div class="vital-value">' + new Date(patient.last_update).toLocaleTimeString() + '</div></div>' +
                            '</div>' +
                            '<div class="status ' + patient.status.toLowerCase() + '">' + patient.status + '</div>';
                        grid.appendChild(card);
                    });
                    
                    document.getElementById('last-update').textContent = new Date().toLocaleTimeString();
                })
                .catch(error => console.error('Error:', error));
        }
        
        function checkHealth() {
            fetch('/health')
                .then(response => response.json())
                .then(health => {
                    document.getElementById('region-info').textContent = 'Region: ' + health.region + ' (' + health.environment + ')';
                })
                .catch(error => console.error('Health check failed:', error));
        }
        
        function simulateVitals() {
            fetch('/api/simulate_vitals').then(() => loadPatients());
        }
        
        // Initialize
        loadPatients();
        checkHealth();
        
        // Auto-refresh
        setInterval(simulateVitals, 8000);
        setInterval(checkHealth, 15000);
    </script>
</body>
</html>
HTMLEOF

# Create systemd service
cat > /etc/systemd/system/patient-monitor.service << 'SERVICEEOF'
[Unit]
Description=Healthcare Patient Monitor with Full Stack DR
After=network.target

[Service]
Type=simple
User=opc
WorkingDirectory=/opt/patient-monitor
ExecStart=/usr/bin/python3 patient-monitor.py
Restart=always
RestartSec=10
Environment=OCI_REGION=${region}
Environment=INSTANCE_ID=$INSTANCE_ID
Environment=ENVIRONMENT_SUFFIX=${environment_suffix}

[Install]
WantedBy=multi-user.target
SERVICEEOF

# Set permissions and start
chown -R opc:opc /opt/patient-monitor
chmod +x /opt/patient-monitor/patient-monitor.py

systemctl daemon-reload
systemctl enable patient-monitor
systemctl start patient-monitor

# Disable firewall for demo
systemctl stop firewalld
systemctl disable firewalld

echo "Healthcare setup completed at $(date)"

# Verify service
sleep 10
if systemctl is-active --quiet patient-monitor; then
    echo "✓ Patient Monitor service is running"
else
    echo "✗ Patient Monitor service failed"
    systemctl status patient-monitor --no-pager -l
fi