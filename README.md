## Telegram-like Messenger (DevOps Demo)

Минимальный учебный проект мессенджера в стиле Telegram, предназначенный для демонстрации навыков DevOps: контейнеризация, CI/CD, Kubernetes, Helm и Ansible. Функциональность приложения упрощена до одного эндпоинта с сообщениями.

### Архитектура

- **frontend**: статика на `nginx` с простым Telegram-подобным UI и кнопкой **Load messages**, которая делает `fetch /messages`.
- **backend**: сервис на **FastAPI** (`/health`, `/messages`), разворачиваемый в Kubernetes.
- **database**: **PostgreSQL**, устанавливается и настраивается через **Ansible** (создание БД `messenger` и пользователя).

### CI/CD pipeline (.gitlab-ci.yml)

- **stages**:
  - **prebuild**: простой шаг `echo "prepare"` для проверки пайплайна.
  - **build**: job `build-backend` собирает Docker-образ `messenger-backend` из директории `backend` с помощью Docker-in-Docker.
  - **deploy**: job `deploy` выполняет `kubectl apply -n messenger -f k8s/`, а если `kubectl` недоступен на runner'е, вместо этого выполняется `echo "deploy"` (безопасно для чужой инфраструктуры).

Таким образом, пайплайн демонстрирует полный путь от сборки образа до деплоя в Kubernetes, но остаётся безопасным и изолированным.

### Kubernetes (namespace messenger)

- Все Kubernetes-ресурсы изолированы в **namespace `messenger`**.
- Все имена начинаются с префикса **`messenger-`**:
  - **Namespace**: `messenger`
  - **Deployment**: `messenger-backend`
  - **Service**: `messenger-service` (тип `NodePort`, порт `30080`).
- Файлы манифестов:
  - `k8s/namespace.yaml`
  - `k8s/deployment.yaml`
  - `k8s/service.yaml`
- **Ingress не используется** — доступ возможен через NodePort (например, `NODE_IP:30080`).

### Helm (директория helm/)

Создан минимальный Helm chart:

- `helm/Chart.yaml` — метаданные чарта.
- `helm/values.yaml` — все настраиваемые параметры:
  - `namespace`
  - `replicaCount`
  - блок `image` (repository, tag, pullPolicy)
  - блок `service` (name, type, port, targetPort, nodePort)
- `helm/templates/deployment.yaml` — шаблон Deployment `messenger-backend`.
- `helm/templates/service.yaml` — шаблон Service `messenger-service`.

Почти все параметры вынесены в `values.yaml`, что показывает, зачем нужен Helm: один шаблон, множество окружений.

### Ansible (PostgreSQL)

Файл `ansible/playbook.yml` выполняет:

- установку PostgreSQL (через `package`/`apt` в зависимости от дистрибутива);
- запуск и включение сервиса PostgreSQL;
- создание базы данных `messenger`;
- создание пользователя `messenger_user` с паролем `messenger_password` и правами на БД `messenger`.

Этот плейбук можно запускать на любом хосте (в инвентаре Ansible), чтобы быстро подготовить БД для мессенджера.

### Инструкция запуска (локально, упрощённо)

1. **Backend (FastAPI)**:
   - Локально (без Docker):
     - Установить зависимости: `pip install fastapi uvicorn[standard]`.
     - Запуск: `uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000`.
   - Через Docker:
     - `docker build -t messenger-backend ./backend`
     - `docker run --rm -p 8000:8000 messenger-backend`

2. **Frontend (nginx)**:
   - Через Docker:
     - `docker build -t messenger-frontend ./frontend`
     - `docker run --rm -p 8080:80 messenger-frontend`
   - Открыть в браузере `http://localhost:8080` и нажать кнопку **Load messages** (при условии, что backend доступен по `/messages`, например через reverse-proxy или общий ingress/Service).

3. **Kubernetes**:
   - Применить namespace и манифесты:
     - `kubectl apply -f k8s/namespace.yaml`
     - `kubectl apply -n messenger -f k8s/deployment.yaml`
     - `kubectl apply -n messenger -f k8s/service.yaml`
   - Проверить:
     - `kubectl get all -n messenger`
   - Доступ к сервису:
     - `NODE_IP:30080` (NodePort), при условии, что есть проброс на backend.

4. **Ansible (PostgreSQL)**:
   - Подготовить `inventory` с нужным хостом.
   - Запустить:
     - `ansible-playbook -i inventory ansible/playbook.yml`

### Ответы для защиты

- **Что такое CI/CD?**  
  CI/CD — это набор практик автоматизации, где **Continuous Integration** (непрерывная интеграция) автоматически собирает и проверяет код при каждом изменении, а **Continuous Delivery/Deployment** (непрерывная доставка/развёртывание) автоматически выкатывает новые версии приложения в целевое окружение. Цель — быстрее и надёжнее доставлять изменения от разработчика до продакшена.

- **Что делает Kubernetes?**  
  Kubernetes управляет контейнерами в кластере: планирует их запуск на нодах, перезапускает упавшие поды, масштабирует количество реплик, делает сервисы доступными по сети, а также обеспечивает декларативный подход — мы описываем желаемое состояние (манифестами), а Kubernetes поддерживает его автоматически.

- **Зачем нужен Helm?**  
  Helm — это менеджер пакетов для Kubernetes. Он позволяет описывать манифесты в виде шаблонов и выносить параметры в `values.yaml`. Это упрощает установку и обновление приложений в разных окружениях (dev, stage, prod) без копирования и правки десятков YAML-файлов.

- **Зачем нужен Ansible?**  
  Ansible — инструмент конфигурационного управления. Он описывает состояние серверов (какие пакеты должны быть установлены, какие сервисы запущены, какие пользователи и базы созданы) в виде декларативных плейбуков. В этом проекте Ansible используется для автоматической установки и настройки PostgreSQL, чтобы инфраструктура БД была воспроизводимой и управляемой.

