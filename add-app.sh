#!/bin/bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Находим следующий номер
NEXT=1
while docker ps -a --format "{{.Names}}" | grep -q "csharp-app${NEXT}"; do
    NEXT=$((NEXT + 1))
done

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}     ДОБАВЛЕНИЕ НОВОГО BACKEND ИНСТАНСА${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

echo -e "\n${YELLOW}📊 Добавляем csharp-app${NEXT}${NC}"

# Запускаем новый контейнер с алиасом backend
docker run -d \
  --name csharp-app${NEXT} \
  --network nginx-lab_shared_network \
  --network-alias backend \
  -e INSTANCE_ID=${NEXT} \
  -e ASPNETCORE_URLS=http://+:8080 \
  -e DB_CONNECTION_STRING="Host=postgres-db;Database=healthtracker;Username=postgres;Password=postgres" \
  nginx-lab-server:latest

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ csharp-app${NEXT} создан с алиасом backend${NC}"
    
    # Ждем пару секунд для регистрации в DNS
    sleep 3
    
    # Перезагружаем nginx для обновления DNS кэша
    echo -e "${BLUE}🔄 Перезагрузка Nginx...${NC}"
    docker exec nginx-proxy nginx -s reload
    
    echo -e "\n${GREEN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}✅ НОВЫЙ ИНСТАНС ДОБАВЛЕН!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
    
    echo -e "\n${YELLOW}📊 Текущие контейнеры:${NC}"
    docker ps --format "table {{.Names}}\t{{.Status}}" | grep "csharp-app"
    
    echo -e "\n${YELLOW}🔍 DNS резолвинг backend:${NC}"
    docker exec nginx-proxy nslookup backend | grep -c "Address"
    
    echo -e "\n${YELLOW}🧪 Проверка балансировки:${NC}"
    for i in {1..20}; do
        curl -k -s https://localhost/instance | jq -r '.instance'
    done | sort | uniq -c
else
    echo -e "\n${RED}❌ Ошибка при создании csharp-app${NEXT}${NC}"
fi
