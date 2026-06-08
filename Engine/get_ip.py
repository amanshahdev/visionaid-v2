#!/usr/bin/env python3
"""
Script to find your computer's IP address for Flutter configuration
"""

import socket
import subprocess
import platform

def get_local_ip():
    """Get the local IP address"""
    try:
        # Connect to a remote address to get local IP
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
        s.close()
        return local_ip
    except Exception:
        return "127.0.0.1"

def get_all_ips():
    """Get all available IP addresses"""
    ips = []
    try:
        hostname = socket.gethostname()
        ips.append(socket.gethostbyname(hostname))
    except:
        pass
    
    # Get local IP
    local_ip = get_local_ip()
    if local_ip not in ips:
        ips.append(local_ip)
    
    return ips

def main():
    print("🌐 Finding your computer's IP address...")
    print("=" * 50)
    
    # Get all IPs
    ips = get_all_ips()
    
    print("Available IP addresses:")
    for i, ip in enumerate(ips, 1):
        print(f"{i}. {ip}")
    
    print("\n📱 For Flutter app configuration:")
    print("Update lib/config/app_config.dart:")
    print("Change defaultBackendHost to one of the above IPs + ':8000'")
    print("\nExample:")
    print(f"static const String defaultBackendHost = '{ips[0]}:8000';")
    
    print("\n🔧 To test the backend:")
    print("1. Start the backend: python main.py")
    print("2. Test connection: python test_backend.py")
    print("3. Run Flutter app: flutter run")

if __name__ == "__main__":
    main() 