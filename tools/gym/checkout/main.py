from fastapi import FastAPI

app = FastAPI()


@app.get("/api")
def revision():
    return "first"
