from fastapi import FastAPI
from app.routes import diagnose_routes
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="MediVision AI API")

# --- CORS Middleware ---
# This is crucial to allow your Flutter app to communicate with this backend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allows all origins (change in production)
    allow_credentials=True,
    allow_methods=["*"],  # Allows all methods
    allow_headers=["*"],  # Allows all headers
)

@app.get("/")
def read_root():
    return {"message": "Welcome to the MediVision AI API"}

# Include the diagnosis routes
app.include_router(diagnose_routes.router, prefix="/api")