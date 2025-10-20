
FROM dd-base:latest

SHELL ["/bin/bash", "-c"]

WORKDIR /app

# Application layer: add camera_ros and python requirements
RUN mkdir -p /app/src

# Expect Open3D wheels to be produced by the separate builder and placed into ./dist-wheels
# Install minimal runtime deps and ensure pip-managed numpy
RUN apt-get update && apt-get install -y --no-install-recommends \
  python3-pip python3-dev \
  libglu1-mesa-dev libjpeg-dev \
  && rm -rf /var/lib/apt/lists/*

# If a wheel was produced by the builder and mounted into /dist-wheels during build, install it
RUN if compgen -G "/dist/*.whl" > /dev/null; then \
      python3 -m pip install --no-cache-dir --break-system-packages --upgrade --ignore-installed "numpy<2.3.0,>=2" || true; \
      python3 -m pip install --no-cache-dir /dist/*.whl || true; \
    fi

# Install remaining Python requirements
COPY requirements.txt /app/requirements.txt
## Install a pip-managed numpy to avoid uninstalling the Debian-provided package
RUN python3 -m pip install --no-cache-dir --break-system-packages --upgrade --ignore-installed "numpy<2.3.0,>=2"


RUN source /opt/ros/$ROS_DISTRO/setup.bash \
  && cd /app \
  && rosdep install -y --from-paths src --ignore-src --rosdistro $ROS_DISTRO --skip-keys=libcamera \
  && colcon build --event-handlers=console_direct+ || true

COPY docker_entrypoint.sh /app/
RUN chmod +x /app/docker_entrypoint.sh

ENTRYPOINT ["/app/docker_entrypoint.sh"]
CMD ["bash"]