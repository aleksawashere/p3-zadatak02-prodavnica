FROM node:24-alpine
WORKDIR /app
# ZAHTEV 1: kopirati package.json i package-lock.json

# ZAHTEV 1: instalirati pakete

COPY . .
EXPOSE 3000
# ZAHTEV 1: pokrenuti razvojni server (npm run dev)
