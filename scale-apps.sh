#!/bin/bash

# Скрипт для масштабирования количества backend инстансов
# Использование: ./scale-apps.sh 5

if [ -z "$1" ]; then
    echo "Использование: ./scale-apps.sh <количество_инстансов>"
    echo "Пример: ./scale-apps.sh 5"
    exit 1
fi

TARGET_COUNT=$1
CURRENT_COUNT=$(docker ps --format "{{.Names}}" | grep -c "csharp-app")

echo "📊 Текущее количество инстансов: $CURRENT_COUNT"
echo "🎯 Целевое количество: $TARGET_COUNT"

if [ $TARGET_COUNT -gt $CURRENT_COUNT ]; then
    # Добавляем новые инстансы
    for i in $(seq $((CURRENT_COUNT + 1)) $TARGET_COUNT); do
        echo "➕ Добавление app$i..."
        ./add-app.sh $i
    done
elif [ $TARGET_COUNT -lt $CURRENT_COUNT ]; then
    # Удаляем лишние инстансы
    for i in $(seq $((TARGET_COUNT + 1)) $CURRENT_COUNT); do
        echo "➖ Удаление app$i..."
        docker stop csharp-app$i
        docker rm csharp-app$i
    done
else
    echo "✅ Количество инстансов уже равно $TARGET_COUNT"
fi

echo ""
echo "📊 Итоговое состояние:"
docker ps --format "table {{.Names}}\t{{.Status}}" | grep -E "csharp|nginx"
