# CI/CD lab fixture only; not the AI platform runtime.
FROM python:3.12-alpine
WORKDIR /srv
COPY index.html healthz ./
USER 10001:10001
EXPOSE 8080
CMD ["python", "-B", "-m", "http.server", "8080", "--bind", "0.0.0.0", "--directory", "/srv"]
