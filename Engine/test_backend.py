#!/usr/bin/env python3
"""
Test script for VisionAID Backend
Run this to test if the backend is working correctly
"""

import requests
import json
import os
from PIL import Image
import pytesseract

def test_backend_health():
    """Test if the backend is running"""
    try:
        response = requests.get('http://localhost:8000/health', timeout=5)
        print(f"✅ Health check: {response.status_code}")
        print(f"Response: {response.json()}")
        return True
    except requests.exceptions.ConnectionError:
        print("❌ Backend is not running. Please start the server first.")
        return False
    except Exception as e:
        print(f"❌ Health check failed: {e}")
        return False

def test_tesseract():
    """Test if Tesseract is working"""
    try:
        # Create a simple test image with text
        from PIL import Image, ImageDraw, ImageFont
        
        # Create a white image
        img = Image.new('RGB', (200, 50), color='white')
        draw = ImageDraw.Draw(img)
        
        # Try to add text (font might not be available)
        try:
            draw.text((10, 10), "Test Text", fill='black')
        except:
            # If font fails, just draw some rectangles to simulate text
            draw.rectangle([10, 10, 100, 30], fill='black')
        
        # Save test image
        test_image_path = "test_image.png"
        img.save(test_image_path)
        
        # Try OCR
        text = pytesseract.image_to_string(img, lang='eng')
        print(f"✅ Tesseract test: Extracted text: '{text.strip()}'")
        
        # Clean up
        if os.path.exists(test_image_path):
            os.remove(test_image_path)
        
        return True
    except Exception as e:
        print(f"❌ Tesseract test failed: {e}")
        return False

def test_file_upload():
    """Test file upload functionality"""
    try:
        # Create a test image
        from PIL import Image, ImageDraw
        
        img = Image.new('RGB', (200, 50), color='white')
        draw = ImageDraw.Draw(img)
        draw.rectangle([10, 10, 100, 30], fill='black')
        
        test_image_path = "test_upload.png"
        img.save(test_image_path)
        
        # Upload to backend
        with open(test_image_path, 'rb') as f:
            files = {'file': ('test.png', f, 'image/png')}
            response = requests.post('http://localhost:8000/extract/', files=files, timeout=30)
        
        print(f"✅ File upload test: {response.status_code}")
        if response.status_code == 200:
            data = response.json()
            print(f"Extracted text: {data.get('extracted_text', 'N/A')}")
            print(f"Detected language: {data.get('detected_language', 'N/A')}")
            print(f"Audio file: {data.get('audio_file', 'N/A')}")
        
        # Clean up
        if os.path.exists(test_image_path):
            os.remove(test_image_path)
        
        return response.status_code == 200
    except Exception as e:
        print(f"❌ File upload test failed: {e}")
        return False

def main():
    print("🧪 Testing VisionAID Backend...")
    print("=" * 50)
    
    # Test 1: Health check
    print("\n1. Testing backend health...")
    if not test_backend_health():
        print("Backend is not running. Please start it with: python main.py")
        return
    
    # Test 2: Tesseract
    print("\n2. Testing Tesseract OCR...")
    test_tesseract()
    
    # Test 3: File upload
    print("\n3. Testing file upload...")
    test_file_upload()
    
    print("\n" + "=" * 50)
    print("✅ Testing complete!")

if __name__ == "__main__":
    main() 