FROM ubuntu:22.04
WORKDIR /app
COPY fabryka.sh .
CMD ["bash", "fabryka.sh"]