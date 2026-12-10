# Documentación de Seguridad — Unidad 3
**Proyecto:** Plataforma Premios Pedro Sienna  
**Integrantes:** Luis Benavides Guerrero y Martín Fuentes  
**Infraestructura:** AWS EC2 (`54.175.241.193`, Ubuntu Linux) con Docker Compose (5 servicios / 6 contenedores activos)

---

## 1. Medidas de Hardening (Sistema Operativo y Servicios)

### 1.1 Acceso Remoto (SSH) y Host
* **Configuración SSH (`infrastructure/hardening/ssh-99-hardening.conf`):** Se deshabilitó el acceso directo de `root`, se desactivó la autenticación por contraseña exigiendo exclusivamente llave pública Ed25519, y se configuraron límites de intentos de autenticación y tiempos de espera de sesión.
* **Protección contra fuerza bruta e integridad:** Se instaló y activó `fail2ban` para bloqueo automático ante intentos fallidos de acceso y `rkhunter` para detección de rootkits e integridad del host.
* **Parámetros de kernel (`infrastructure/hardening/sysctl-99-hardening.conf`):** Se endureció la pila de red del sistema operativo mediante `sysctl`.

### 1.2 Servicios, Contenedores y Gateway Nginx
Los contenedores de aplicación (`gateway`, `frontend`, `backend` con 2 réplicas y `ai_service`) operan sin privilegios `root`. Únicamente el contenedor de base de datos (`postgres:14.15-alpine`) requiere inicialización privilegiada temporal para gestionar permisos de su volumen persistente antes de bajar privilegios al usuario `postgres`.
* **Inmutabilidad y privilegios mínimos:** Se configuraron sistemas de archivos de solo lectura (`read_only: true` con `tmpfs` para rutas temporales), eliminación de capacidades del kernel (`cap_drop: [ALL]`) y bloqueo de escalada de privilegios (`no-new-privileges:true`).
* **Eliminación de superficies innecesarias:** Se retiró Portainer junto con la exposición del socket de Docker (`/var/run/docker.sock`) y se aislaron los servicios internos mediante la red `backend_net` (`internal: true`).
* **Ocultamiento de versión y cabeceras HTTP de seguridad:** En el gateway Nginx se aplicó `server_tokens off;` (ocultando `nginx 1.25.3`) y se configuraron las cabeceras:
  * `Strict-Transport-Security: max-age=31536000; includeSubDomains`
  * `X-Frame-Options: SAMEORIGIN`
  * `X-Content-Type-Options: nosniff`
  * `Referrer-Policy: strict-origin-when-cross-origin`
  * `Permissions-Policy: geolocation=(), microphone=(), camera=()`
  * `Content-Security-Policy: default-src 'self'; ...`

---

## 2. Cifrado en Tránsito y en Reposo

### 2.1 Cifrado en Tránsito (HTTPS/TLS)
* **Redirección forzada:** Todo el tráfico entrante por HTTP (`80/tcp`) responde `301 Moved Permanently` hacia HTTPS (`443/tcp`) con soporte `HTTP/2`.
* **Endurecimiento TLS:** Se deshabilitaron protocolos obsoletos (`SSLv3`, `TLS 1.0`, `TLS 1.1`), permitiendo únicamente **`TLSv1.2` y `TLSv1.3`** con preferencia de cifrados del servidor y calificación **`least strength: A`** verificada con `nmap --script ssl-enum-ciphers`.
* **Renovación automática:** Se implementó el script `scripts/renovar_certificado.sh` programado mediante `cron` mensual para renovar el certificado TLS y recargar Nginx sin interrupción del servicio.

### 2.2 Protección de Secretos y Datos en Reposo
* **Gestión de secretos:** Ninguna contraseña ni llave privada se almacena en el repositorio. Las credenciales de base de datos y API residen en un archivo `.env` local excluido mediante `.gitignore`. Se eligió esta estrategia por ser liviana y reproducible en despliegue con Docker Compose.
* **Datos sensibles y respaldo cifrado:** En la plataforma Premios Pedro Sienna los datos sensibles corresponden a los registros de votación, reseñas y credenciales almacenadas en `pedro_sienna_db`. Para protegerlos en reposo se implementó `scripts/backup_cifrado.sh`, que exporta y comprime la base de datos cifrándola con **OpenSSL AES-256-CBC + PBKDF2** usando una llave simétrica de 256 bits almacenada fuera del repositorio.

---

## 3. Firewall y Segmentación de Red

### 3.1 Política Default-Deny (UFW + AWS Security Group)
Se aplica defensa en profundidad en dos capas (script reproducible en `scripts/firewall_ufw.sh`):

| Puerto / Protocolo | Política UFW | Regla AWS Security Group (`sienna-ml-sg`) | Justificación |
| :--- | :--- | :--- | :--- |
| **Por defecto (entrante)** | `DENY` | Bloqueo implícito | Política `default-deny`: rechaza cualquier tráfico no autorizado |
| **80/tcp (HTTP)** | `ALLOW IN` | `0.0.0.0/0` | Necesario únicamente para redirigir (`301`) a HTTPS |
| **443/tcp (HTTPS)** | `ALLOW IN` | `0.0.0.0/0` | Único punto de entrada cifrado hacia el Gateway Nginx |
| **22/tcp (SSH)** | `ALLOW IN` | Restringido a IPs `/32` del equipo | Administración remota segura solo desde orígenes autorizados |
| **9000/tcp y otros** | Bloqueado | Eliminado | Servicios administrativos/internos cerrados hacia Internet |

### 3.2 Segmentación de Redes Docker
Únicamente el contenedor `proyecto-sienna-gateway-1` publica puertos al host (`80` y `443`). Los contenedores `frontend` (`80/tcp`), `backend-1` y `backend-2` (`4000/tcp`), `ai_service` (`8000/tcp`) y `database` (`5432/tcp`) se comunican exclusivamente a través de redes internas de Docker, impidiendo el acceso directo desde el exterior.

---

## 4. Evidencia Comparativa (Antes vs. Después)

Todas las salidas originales se encuentran en `docs/evidencia/antes/` y `docs/evidencia/despues/`.

| Control / Herramienta | Antes (Línea Base) | Después (Hardening) | Mejora Evidenciada |
| :--- | :--- | :--- | :--- |
| **Lynis (Hardening Index)** | `64` | `66` | +2 puntos por endurecimiento SSH, `sysctl`, UFW, `fail2ban` y `rkhunter` |
| **Nmap externo (`54.175.241.193`)** | `22/tcp` (OpenSSH 10.2p1), `80/tcp` (nginx 1.25.3); 996 filtrados | Solo `80/tcp` (nginx) y `443/tcp` (nginx); 998 filtrados | SSH oculto al exterior, TLS activo y versión de Nginx oculta |
| **Firewall del SO (UFW)** | Inactivo | Activo (`default deny incoming`, solo `22`, `80`, `443`) | Control perimetral activo a nivel de host |
| **Cabeceras HTTP/HTTPS** | HTTP plano sin cabeceras de seguridad | `301` a HTTPS, `HTTP/2`, HSTS, CSP, `X-Frame-Options`, `nosniff`, `Referrer-Policy`, `Permissions-Policy` | Protección contra downgrade, clickjacking, XSS y MIME sniffing |
| **Auditoría TLS (`nmap`)** | Sin HTTPS configurado | Solo `TLSv1.2` y `TLSv1.3`, `least strength: A` | Cifrado en tránsito robusto sin versiones obsoletas |
| **Respaldos PostgreSQL** | SQL en texto plano (`backup.sh`) | Comprimido y cifrado AES-256-CBC (`backup_cifrado.sh`) | Confidencialidad de respaldos en reposo |
| **Escaneo de secretos (`gitleaks`)** | Sin leaks | `0 leaks found` (6 commits auditados) | Cero credenciales o llaves filtradas en Git |
| **Vulnerabilidades (`Trivy`)** | Inventario inicial en 5 imágenes | Re-escaneo documentado en `trivy_*_despues.txt` (0 críticos en `ai_service`, inventario actualizado en el resto) | Visibilidad completa de CVEs para plan de actualización |

---

## 5. Limitaciones y Riesgos Residuales

1. **Certificado autofirmado:** Al desplegarse sobre una IP pública de AWS EC2 sin un dominio DNS registrado, se utiliza un certificado autofirmado con OpenSSL (genera advertencia en navegadores). En un entorno productivo real se asociaría un dominio propio y se emitiría con Let's Encrypt + Certbot.
2. **Vulnerabilidades base detectadas por Trivy:** Se mantienen vulnerabilidades `HIGH` y `CRITICAL` heredadas de imágenes base antiguas (por ejemplo, `postgres:14.15-alpine` sobre Alpine 3.21 sin soporte extendido y dependencias de `frontend`/`backend`). Su mitigación requiere actualizar las versiones mayores de las imágenes base y dependencias en un ciclo controlado de pruebas.
3. **Almacenamiento de secretos en `.env` local:** Aunque `.env` está fuera de Git, depende de los permisos del host. Como evolución futura se recomienda migrar las credenciales a un gestor centralizado como AWS Secrets Manager o HashiCorp Vault.
