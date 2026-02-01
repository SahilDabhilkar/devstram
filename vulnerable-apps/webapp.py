#!/usr/bin/env python3
"""
Vulnerable DevOps Dashboard Application
Contains multiple security issues for educational purposes
"""

from flask import Flask, request, jsonify, render_template_string
import subprocess
import os
import jwt
import datetime
import yaml
import pickle
import base64
from functools import wraps

app = Flask(__name__)

# SECURITY ISSUE: Hardcoded secret key
SECRET_KEY = 'dev-secret-key-change-in-production-2024'
app.config['SECRET_KEY'] = SECRET_KEY

# SECURITY ISSUE: Debug mode enabled in production
app.config['DEBUG'] = True

# Simulated database (in real scenario, this would be actual DB)
USERS_DB = {
    'admin': {
        'password': 'Admin@Pipeline2024!',
        'role': 'admin',
        'vault_token': 'hvs.CAESIJlU9JkVkM4V...'  # Truncated for security
    },
    'developer': {
        'password': 'DevP@ss123',
        'role': 'developer',
        'vault_token': 'hvs.CAESIAbc123...'
    }
}

def token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        token = request.headers.get('Authorization')
        
        if not token:
            return jsonify({'message': 'Token is missing!'}), 401
        
        try:
            # SECURITY ISSUE: Weak JWT validation
            token = token.replace('Bearer ', '')
            data = jwt.decode(token, SECRET_KEY, algorithms=['HS256', 'RS256'])
        except Exception as e:
            return jsonify({'message': f'Token is invalid: {str(e)}'}), 401
        
        return f(*args, **kwargs)
    
    return decorated

@app.route('/')
def index():
    return render_template_string('''
    <html>
    <head><title>Pipeline DevOps Dashboard</title></head>
    <body>
        <h1>Welcome to Pipeline DevOps Dashboard</h1>
        <p>API Endpoints:</p>
        <ul>
            <li>POST /api/login - Authenticate</li>
            <li>GET /api/deployments - View deployments</li>
            <li>POST /api/deploy - Trigger deployment</li>
            <li>GET /api/health - Health check</li>
            <li>POST /api/config - Update configuration</li>
        </ul>
    </body>
    </html>
    ''')

@app.route('/api/login', methods=['POST'])
def login():
    data = request.get_json()
    username = data.get('username')
    password = data.get('password')
    
    # SECURITY ISSUE: No rate limiting on login attempts
    if username in USERS_DB and USERS_DB[username]['password'] == password:
        # Generate JWT token
        token = jwt.encode({
            'user': username,
            'role': USERS_DB[username]['role'],
            'exp': datetime.datetime.utcnow() + datetime.timedelta(hours=24)
        }, SECRET_KEY, algorithm='HS256')
        
        return jsonify({
            'token': token,
            'role': USERS_DB[username]['role'],
            'vault_token': USERS_DB[username]['vault_token']  # SECURITY ISSUE: Exposing Vault token
        })
    
    return jsonify({'message': 'Invalid credentials'}), 401

@app.route('/api/health', methods=['GET'])
def health():
    # SECURITY ISSUE: Information disclosure
    return jsonify({
        'status': 'healthy',
        'version': '1.0.0',
        'environment': 'production',
        'services': {
            'gitlab': 'http://gitlab.pipeline.htb',
            'vault': 'http://vault.pipeline.htb:8200',
            'registry': 'http://registry.pipeline.htb:5000',
            'kubernetes': 'https://kubernetes.pipeline.htb:6443'
        },
        'docker_socket': os.path.exists('/var/run/docker.sock')
    })

@app.route('/api/deployments', methods=['GET'])
@token_required
def get_deployments():
    # SECURITY ISSUE: Command injection via environment variable
    namespace = request.args.get('namespace', 'default')
    
    try:
        # SECURITY ISSUE: Unsafe command execution
        cmd = f"kubectl get deployments -n {namespace}"
        result = subprocess.check_output(cmd, shell=True, stderr=subprocess.STDOUT)
        return jsonify({'deployments': result.decode()})
    except subprocess.CalledProcessError as e:
        return jsonify({'error': e.output.decode()}), 500

@app.route('/api/deploy', methods=['POST'])
@token_required
def deploy():
    data = request.get_json()
    
    # SECURITY ISSUE: YAML deserialization vulnerability
    if 'config' in data:
        try:
            # SECURITY ISSUE: Unsafe YAML loading
            config = yaml.load(data['config'], Loader=yaml.UnsafeLoader)
            return jsonify({'message': 'Deployment configured', 'config': str(config)})
        except Exception as e:
            return jsonify({'error': str(e)}), 400
    
    return jsonify({'message': 'Config required'}), 400

@app.route('/api/config', methods=['POST'])
@token_required
def update_config():
    data = request.get_json()
    
    # SECURITY ISSUE: Pickle deserialization
    if 'serialized_config' in data:
        try:
            config_data = base64.b64decode(data['serialized_config'])
            # SECURITY ISSUE: Unsafe unpickling
            config = pickle.loads(config_data)
            return jsonify({'message': 'Configuration updated', 'config': str(config)})
        except Exception as e:
            return jsonify({'error': str(e)}), 400
    
    return jsonify({'message': 'No configuration provided'}), 400

@app.route('/api/logs', methods=['GET'])
@token_required
def get_logs():
    # SECURITY ISSUE: Path traversal
    log_file = request.args.get('file', 'app.log')
    log_path = f"/var/log/pipeline/{log_file}"
    
    try:
        # SECURITY ISSUE: No path sanitization
        with open(log_path, 'r') as f:
            return jsonify({'logs': f.read()})
    except Exception as e:
        return jsonify({'error': str(e)}), 404

# SECURITY ISSUE: Secret endpoint for debugging
@app.route('/api/debug/env', methods=['GET'])
def debug_env():
    # SECURITY ISSUE: Environment variables exposed
    if app.config['DEBUG']:
        return jsonify(dict(os.environ))
    return jsonify({'message': 'Debug mode disabled'}), 403

if __name__ == '__main__':
    # SECURITY ISSUE: Running as root, binding to all interfaces
    app.run(host='0.0.0.0', port=5001, debug=True)
