# INTENTIONAL: runs as root, no USER directive - for Checkov/Trivy lab
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# INTENTIONAL: hardcoded env secret
ENV API_SECRET_KEY=sk-live-4eC39HqLyjWDarjtT1zdp7dc

EXPOSE 8080

CMD ["python", "app.py"]
