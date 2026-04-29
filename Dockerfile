FROM laravelfans/laravel:8.83.26

WORKDIR /

# Instala git para poder clonar el repositorio durante el build
RUN apt-get update \
	&& apt-get install -y --no-install-recommends git \
	&& rm -rf /var/lib/apt/lists/*

# Suprime AH00558 definiendo un ServerName global para Apache
RUN echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf \
	&& a2enconf servername

WORKDIR /var/www

RUN rm -rf laravel
# Descarga el proyecto dentro de /app
RUN git clone https://github.com/lk-arpg/lorekeeper laravel

WORKDIR /var/www/laravel

# Instala dependencias de Laravel (PHP)
RUN composer install --no-interaction --prefer-dist --optimize-autoloader

COPY scripts/setup.sh /usr/local/bin/lk-setup.sh
RUN chmod +x /usr/local/bin/lk-setup.sh

# Asegura que exista .env en la imagen y define APP_KEY base para arranque
RUN if [ ! -f .env ] && [ -f .env.example ]; then cp .env.example .env; fi \
	&& if [ -f .env ] && grep -q '^APP_KEY=$' .env; then \
		APP_KEY_VALUE=$(php -r "echo 'base64:'.base64_encode(random_bytes(32));"); \
		sed -i "s|^APP_KEY=$|APP_KEY=${APP_KEY_VALUE}|" .env; \
	fi

# Instala dependencias frontend solo si existen y npm está disponible
RUN if [ -f package.json ] && command -v npm >/dev/null 2>&1; then npm install; fi
