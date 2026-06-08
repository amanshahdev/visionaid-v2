import os
import sys
from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.responses import FileResponse, JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from werkzeug.utils import secure_filename
from PIL import Image
import pytesseract
from gtts import gTTS
import base64
import re
import logging

# Set up logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="VisionAID OCR API", version="1.0.0")

# Add CORS middleware for Flutter
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify your Flutter app's domain
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

UPLOAD_FOLDER = 'uploads'
OUTPUT_FOLDER = 'Output'
os.makedirs(UPLOAD_FOLDER, exist_ok=True)
os.makedirs(OUTPUT_FOLDER, exist_ok=True)

# Try to find Tesseract installation
def find_tesseract():
    """Find Tesseract installation path"""
    possible_paths = [
        r"D:\Tesseract OCR\tesseract.exe",
        r"C:\Program Files\Tesseract-OCR\tesseract.exe",
        r"C:\Program Files (x86)\Tesseract-OCR\tesseract.exe",
        "/usr/bin/tesseract",
        "/usr/local/bin/tesseract",
    ]
    
    for path in possible_paths:
        if os.path.exists(path):
            return path
    
    # Try to find in PATH
    try:
        import subprocess
        result = subprocess.run(['tesseract', '--version'], capture_output=True, text=True)
        if result.returncode == 0:
            return 'tesseract'  # Use system tesseract
    except:
        pass
    
    return None

# Set Tesseract path
tesseract_path = find_tesseract()
if tesseract_path:
    pytesseract.pytesseract.tesseract_cmd = tesseract_path
    logger.info(f"Tesseract found at: {tesseract_path}")
else:
    logger.error("Tesseract not found! Please install Tesseract OCR")
    logger.error("Download from: https://github.com/UB-Mannheim/tesseract/wiki")

# Language mapping for gTTS
LANGUAGE_MAP = {
    'ne': 'ne',  # Nepali
    'en': 'en',  # English
}

def detect_language(text):
    """Detect if text is Nepali or English"""
    nepali_patterns = ['नेपाली', 'म', 'तपाईं', 'हो', 'छैन', 'गर्नुहुन्छ', 'भएको', 'रहेको', 'क', 'को', 'मा', 'ले', 'बाट']
    english_patterns = ['the', 'and', 'or', 'is', 'are', 'was', 'were', 'will', 'have', 'has', 'this', 'that', 'with', 'from']
    
    text_lower = text.lower()
    nepali_count = sum(1 for pattern in nepali_patterns if pattern.lower() in text_lower)
    english_count = sum(1 for pattern in english_patterns if pattern.lower() in text_lower)
    
    return 'ne' if nepali_count > english_count else 'en'

def validate_image_file(file: UploadFile):
    """Validate uploaded file is an image"""
    if not file.content_type or not file.content_type.startswith('image/'):
        raise HTTPException(status_code=400, detail="File must be an image")
    
    # Check file extension
    allowed_extensions = {'.jpg', '.jpeg', '.png', '.bmp', '.tiff', '.webp'}
    file_ext = os.path.splitext(file.filename)[1].lower()
    if file_ext not in allowed_extensions:
        raise HTTPException(status_code=400, detail=f"Unsupported file format. Allowed: {allowed_extensions}")

@app.get("/")
async def read_root():
    return {"message": "Welcome to the Vision Aid OCR API", "status": "running"}

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {"status": "healthy", "tesseract_available": tesseract_path is not None}

@app.post("/extract/")
async def extract_text_and_tts(file: UploadFile = File(...)):
    if not file.filename:
        raise HTTPException(status_code=400, detail="No file uploaded")

    try:
        # Validate file
        validate_image_file(file)
        
        filename = secure_filename(file.filename)
        filepath = os.path.join(UPLOAD_FOLDER, filename)

        # Save the uploaded file temporarily
        with open(filepath, "wb") as buffer:
            buffer.write(await file.read())

        # Check if Tesseract is available
        if not tesseract_path:
            raise HTTPException(status_code=500, detail="Tesseract OCR is not installed or not found")

        # Open image and OCR
        try:
            img = Image.open(filepath)
            # Convert to RGB if necessary
            if img.mode != 'RGB':
                img = img.convert('RGB')
            
            # Try different language configurations
            text = ""
            try:
                # Try with both languages
                text = pytesseract.image_to_string(img, lang='eng+nep')
            except:
                try:
                    # Fallback to English only
                    text = pytesseract.image_to_string(img, lang='eng')
                except Exception as e:
                    logger.error(f"OCR failed: {e}")
                    raise HTTPException(status_code=500, detail=f"OCR processing failed: {str(e)}")

            # Clean text (remove line breaks and extra spaces)
            clean_text = ' '.join(text.splitlines()).strip()
            clean_text = re.sub(r'\s+', ' ', clean_text)  # Remove multiple spaces

            if not clean_text:
                raise HTTPException(status_code=400, detail="No text could be extracted from the image")

            # Detect language
            detected_lang = detect_language(clean_text)
            
            # Save text file
            text_filename_base = filename.rsplit('.', 1)[0]
            text_path = os.path.join(OUTPUT_FOLDER, f"{text_filename_base}.txt")
            with open(text_path, 'w', encoding='utf-8') as f:
                f.write(clean_text)

            # Generate audio file using gTTS with detected language
            audio_path = os.path.join(OUTPUT_FOLDER, f"{text_filename_base}.mp3")
            audio_file = None
            
            try:
                gtts_lang = LANGUAGE_MAP.get(detected_lang, 'en')
                tts = gTTS(text=clean_text, lang=gtts_lang, slow=False)
                tts.save(audio_path)
                if os.path.exists(audio_path) and os.path.getsize(audio_path) > 0:
                    audio_file = f"{text_filename_base}.mp3"
                    logger.info(f"Audio generated successfully: {audio_path}")
                else:
                    logger.warning("Audio file was not created or is empty")
            except Exception as e:
                logger.error(f"Audio generation failed: {e}")
                # Continue without audio if generation fails

            return JSONResponse(content={
                "extracted_text": clean_text,
                "detected_language": detected_lang,
                "text_file": f"{text_filename_base}.txt",
                "audio_file": audio_file,
                "message": "OCR processed successfully"
            })

        except Exception as e:
            logger.error(f"Image processing error: {e}")
            raise HTTPException(status_code=500, detail=f"Image processing failed: {str(e)}")

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        raise HTTPException(status_code=500, detail=f"Processing failed: {str(e)}")
    finally:
        # Clean up the uploaded file after processing
        if 'filepath' in locals() and os.path.exists(filepath):
            try:
                os.remove(filepath)
            except Exception as e:
                logger.warning(f"Failed to clean up uploaded file: {e}")

@app.get("/output/{filename}")
async def get_file(filename: str):
    file_location = os.path.join(OUTPUT_FOLDER, filename)
    if os.path.exists(file_location):
        if filename.endswith('.mp3'):
            return FileResponse(path=file_location, filename=filename, media_type="audio/mpeg")
        elif filename.endswith('.txt'):
            return FileResponse(path=file_location, filename=filename, media_type="text/plain")
        else:
            return FileResponse(path=file_location, filename=filename)
    raise HTTPException(status_code=404, detail="File not found")

@app.get("/saved_files/")
async def list_saved_files():
    files = []
    try:
        for filename in os.listdir(OUTPUT_FOLDER):
            if filename.endswith('.txt'):
                base = filename[:-4]
                audio_file = f"{base}.mp3"
                audio_exists = os.path.exists(os.path.join(OUTPUT_FOLDER, audio_file))
                files.append({
                    "base": base,
                    "text_url": f"/output/{filename}",
                    "audio_url": f"/output/{audio_file}" if audio_exists else None,
                    "timestamp": os.path.getmtime(os.path.join(OUTPUT_FOLDER, filename))
                })
    except Exception as e:
        logger.error(f"Error listing saved files: {e}")
        raise HTTPException(status_code=500, detail="Failed to list saved files")
    
    return JSONResponse(content={"files": files})

if __name__ == "__main__":
    import uvicorn
    logger.info("Starting VisionAID OCR API Server...")
    logger.info(f"Tesseract available: {tesseract_path is not None}")
    uvicorn.run(app, host="0.0.0.0", port=8000, log_level="info")
