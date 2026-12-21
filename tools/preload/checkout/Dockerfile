FROM lab-app:1
WORKDIR /app
COPY main.py .
CMD ["/bin/python", "-m", "uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
