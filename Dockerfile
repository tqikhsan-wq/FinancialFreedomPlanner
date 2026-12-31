# Dockerfile Server Financial Freedom Planner
# Kompatibel langsung untuk Hugging Face Spaces (port 7860) maupun Render.com ($PORT)
FROM python:3.13-slim

# Buat user non-root (standar wajib Hugging Face Spaces)
RUN useradd -m -u 1000 appuser

WORKDIR /srv/app

# Install paket Python yang dibutuhkan server API & model ML
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Salin dataset asli, model ML terlatih, mesin Markowitz/Monte Carlo, dan FastAPI
COPY dataset/ ./dataset/
COPY ml/model_terbaik.joblib ./ml/model_terbaik.joblib
COPY ml/metrics.json ./ml/metrics.json
COPY engine/ ./engine/
COPY api/ ./api/

RUN chown -R appuser:appuser /srv/app
USER appuser

# Port default 7860 untuk Hugging Face Spaces; otomatis mengikuti $PORT bila di Render
EXPOSE 7860
CMD ["sh", "-c", "uvicorn api.main:app --host 0.0.0.0 --port ${PORT:-7860}"]
