#!/bin/bash

# Цвета для вывода
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}     ЗАПУСК ПРОЕКТА: Nginx + C# + Балансировка нагрузки${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

# Проверка наличия Docker
echo -e "\n${YELLOW}[1/6] Проверка Docker...${NC}"
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker не установлен. Пожалуйста, установите Docker Desktop${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker найден${NC}"

# Проверка запущен ли Docker
echo -e "\n${YELLOW}[2/6] Проверка Docker Daemon...${NC}"
if ! docker info &> /dev/null; then
    echo -e "${RED}❌ Docker не запущен. Запустите Docker Desktop${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker запущен${NC}"

# Остановка старых контейнеров
echo -e "\n${YELLOW}[3/6] Остановка старых контейнеров...${NC}"
docker compose down 2>/dev/null
echo -e "${GREEN}✅ Старые контейнеры остановлены${NC}"

# Сборка образов
echo -e "\n${YELLOW}[4/6] Сборка Docker образов...${NC}"
echo -e "${BLUE}Это может занять несколько минут...${NC}"
docker compose build --no-cache
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Ошибка при сборке образов${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Образы собраны${NC}"

# Запуск контейнеров
echo -e "\n${YELLOW}[5/6] Запуск контейнеров...${NC}"
docker compose up -d
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Ошибка при запуске контейнеров${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Контейнеры запущены${NC}"

# Ожидание готовности
echo -e "\n${YELLOW}[6/6] Ожидание готовности сервисов...${NC}"
sleep 5

# Проверка статуса
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ ПРОЕКТ УСПЕШНО ЗАПУЩЕН!${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

echo -e "\n📊 СТАТУС КОНТЕЙНЕРОВ:"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo -e "\n🌐 ДОСТУП К ПРОЕКТУ:"
echo -e "   ${GREEN}https://localhost${NC} (в браузере)"
echo -e "   ${GREEN}https://localhost/static/style.css${NC} (статические файлы)"
echo -e "   ${GREEN}https://localhost/api/info${NC} (API информация)"
echo -e "   ${GREEN}https://localhost/health${NC} (Health check)"

echo -e "\n🧪 ТЕСТИРОВАНИЕ:"
echo -e "   ${YELLOW}curl -k https://localhost/${NC}"
echo -e "   ${YELLOW}./test.sh${NC} (если создан)"

echo -e "\n📝 ПОЛЕЗНЫЕ КОМАНДЫ:"
echo -e "   ${BLUE}docker compose logs -f${NC}    - просмотр логов"
echo -e "   ${BLUE}docker compose ps${NC}          - статус контейнеров"
echo -e "   ${BLUE}docker compose down${NC}        - остановка проекта"
echo -e "   ${BLUE}./stop.sh${NC}                  - остановка (если создан)"

echo -e "\n${GREEN}🎉 ГОТОВО! Откройте https://localhost в браузере${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
