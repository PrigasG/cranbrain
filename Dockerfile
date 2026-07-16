FROM rocker/r-ver:4.5.1

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    pandoc \
    qpdf \
    && rm -rf /var/lib/apt/lists/*

RUN R -q -e "install.packages(c('callr', 'shiny'), repos = 'https://cloud.r-project.org')"

WORKDIR /opt/cranbrain
COPY . /opt/cranbrain
RUN R CMD INSTALL .

RUN useradd -m -u 1000 user
USER user
WORKDIR /home/user/app

EXPOSE 7860

CMD ["Rscript", "/opt/cranbrain/docker-run.R"]
