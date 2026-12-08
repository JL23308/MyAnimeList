ARG PYTHON_VERSION=3.15
FROM python:${PYTHON_VERSION}-slim

WORKDIR /app/outils
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY *.py .
CMD ["python", "importer.py"]
