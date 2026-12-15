FROM python:3.12-slim

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app
COPY src/main.py .

# Chay bang user thuong (UID 10001), khong dung root
USER 10001
EXPOSE 8080
CMD ["python", "main.py"]
