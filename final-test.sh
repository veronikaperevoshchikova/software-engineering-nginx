#!/bin/bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'



echo -e "\n${YELLOW}[1] ТЕСТ БАЛАНСИРОВКИ (10 запросов)${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
for i in {1..10}; do
    INSTANCE=$(curl -k -s https://localhost/instance | jq -r '.instance' 2>/dev/null)
    echo -e "  Запрос $i → ${GREEN}Instance $INSTANCE${NC}"
done

echo -e "\n${YELLOW}[2] СТАТИСТИКА (20 запросов)${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
for i in {1..20}; do
    curl -k -s https://localhost/instance | jq -r '.instance' 2>/dev/null
done | sort | uniq -c | while read count instance; do
    echo -e "  Instance $instance: ${GREEN}${count}${NC} запросов"
done

echo -e "\n${YELLOW}[3] СТАТИЧЕСКИЕ ФАЙЛЫ${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
STATUS=$(curl -k -s -o /dev/null -w "%{http_code}" https://localhost/static/style.css)
if [ "$STATUS" = "200" ]; then
    echo -e "  Статус: ${GREEN}✓ HTTP $STATUS${NC}"
    echo -e "  Содержимое: ${GREEN}$(curl -k -s https://localhost/static/style.css | head -1)${NC}"
else
    echo -e "  Статус: ${RED}✗ HTTP $STATUS${NC}"
fi

echo -e "\n${YELLOW}[4] ПРЯМОЙ ДОСТУП К БЭКЕНДАМ${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
if curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/ --max-time 2 2>/dev/null | grep -q "000"; then
    echo -e "  Доступ с хоста: ${GREEN}✓ Закрыт (Connection refused)${NC}"
else
    echo -e "  Доступ с хоста: ${RED}✗ Открыт${NC}"
fi

echo -e "\n${YELLOW}[5] HTTP → HTTPS РЕДИРЕКТ${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
REDIRECT=$(curl -s -o /dev/null -w "%{redirect_url}" http://localhost/)
if [[ "$REDIRECT" == "https://localhost/" ]]; then
    echo -e "  Редирект: ${GREEN}✓ $REDIRECT${NC}"
else
    echo -e "  Редирект: ${RED}✗${NC}"
fi

echo -e "\n${YELLOW}[6] ЗАГОЛОВОК X-Backend-Server${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
for i in 1 2 3; do
    BACKEND=$(curl -k -s -I https://localhost/instance 2>/dev/null | grep -i "x-backend-server" | awk '{print $2}')
    echo -e "  Запрос $i: ${GREEN}$BACKEND${NC}"
done

echo -e "\n${YELLOW}[7] КОНТЕЙНЕРЫ${NC}"
echo -e "${BLUE}────────────────────────────────────────────────────────${NC}"
docker ps --format "table {{.Names}}\t{{.Status}}" | grep -E "csharp|nginx"

