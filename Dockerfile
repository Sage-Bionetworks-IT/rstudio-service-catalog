FROM rocker/tidyverse:4.6.2

# no login required
ENV DISABLE_AUTH=true

RUN apt-get -y update && \
apt-get -y upgrade && \
apt-get -y install libpng-dev \
linux-libc-dev \
libcurl4-openssl-dev \
libxml2-dev \
libfontconfig1-dev \
libgit2-dev \
libfontconfig1-dev \
libfribidi-dev \
libfreetype6-dev \
libpng-dev \
libtiff5-dev \
libjpeg-dev \
libharfbuzz-dev \
python3 \
python3-pip \
python3-venv \
python3-boto3 \
python-is-python3 && \
apt-get clean

USER rstudio

# Install R packages
ADD install_packages_or_fail.R /
ADD install_versioned_package_or_fail.R /
# synapser depends on rjson 0.2.21, but a newer version is installed by default
RUN Rscript --no-save install_versioned_package_or_fail.R rjson 0.2.21
RUN Rscript --no-save install_packages_or_fail.R devtools BiocManager reticulate

# install BioConductor (v. 3.24 is for R version 4.6)
RUN Rscript -e 'BiocManager::install(version = "3.24")'

RUN Rscript -e "reticulate::install_python(version = '3.10.11')"
RUN Rscript -e "reticulate::virtualenv_create(envname='r-reticulate',version = '3.10.11')"
RUN Rscript -e "reticulate::use_virtualenv('r-reticulate')"

# Install synapser and, by extension, the synapse Python client
RUN Rscript --no-save install_packages_or_fail.R synapser

# Install Python package boto3, which will be used by the synapse Python client,
# and upgrade setuptools in the venv to address CVE-2025-47273
RUN R -e "reticulate::virtualenv_install(reticulate::virtualenv_list()[1], c('boto3', 'setuptools>=78.1.1'))"

# Let rstudio have sudo access without having to enter a password
USER root
RUN echo 'rstudio   ALL=(ALL) NOPASSWD:ALL' | sudo EDITOR='tee -a' visudo
