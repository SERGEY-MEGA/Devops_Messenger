from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="Messenger Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def read_health() -> dict:
    return {"status": "ok"}


@app.get("/messages")
def read_messages() -> list[dict]:
    import os

    greeting = os.getenv("APP_GREETING", "hello")
    return [{"text": greeting}]


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="0.0.0.0", port=8000)

