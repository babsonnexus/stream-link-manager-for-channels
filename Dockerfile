FROM python:3.12-slim

# Install system dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    libssl-dev \
    libffi-dev \
    python3-dev \
    curl \
    xvfb \
    xauth \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Set the working directory in the container
WORKDIR /app

# Copy the requirements file into the container
COPY requirements.txt .

# Show the requirements in the build output.
RUN cat requirements.txt

# Install any needed packages specified in requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

# Install Playwright Chromium and its system dependencies
RUN python -m playwright install --with-deps chromium

# Remove any Node.js package installed by Playwright's system dependencies
RUN apt-get update \
    && apt-get purge -y nodejs npm \
    && apt-get autoremove -y \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js (LTS) and npm at the required version
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
    && apt-get update \
    && apt-get install -y --allow-downgrades nodejs=24.13.0-1nodesource1 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Force Playwright to use system Node.js instead of bundled one
ENV PLAYWRIGHT_NODEJS_PATH="/usr/bin/node"

# Explicitly allow Node to read files and spawn processes
ENV NODE_OPTIONS="--allow-fs-read=* --allow-child-process --no-warnings"

# Update yt-dlp to the bleeding edge to fix Docker issues
RUN pip install -U pip hatchling wheel
RUN pip install --force-reinstall "yt-dlp[default] @ https://github.com/yt-dlp/yt-dlp/archive/master.tar.gz"

# Copy the rest of the application code into the container
COPY . .

# Keep Xvfb and the application under a signal-forwarding init process.
RUN apt-get update \
    && apt-get install -y --no-install-recommends tini \
    && rm -rf /var/lib/apt/lists/*

# Make port 5000 available to the world outside this container
EXPOSE 5000

# Define environment variable
ENV PORT=5000

# Run the application with a virtual display for headed Playwright Chromium.
ENTRYPOINT ["tini", "-g", "--"]
CMD ["xvfb-run", "-a", "python", "slm.py"]