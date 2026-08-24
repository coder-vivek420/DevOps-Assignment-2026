#!/bin/bash

apt-get update -y
apt-get install -y docker.io nfs-common

systemctl enable docker
systemctl start docker

mkdir -p /mnt/todo-data

# Wait for Storage Server IP
while [ ! -f /tmp/storage-ip ]; do
    sleep 5
done

STORAGE_IP="10.5.2.192"

# Mount persistent storage
mount "${STORAGE_IP}:/srv/todo-data" /mnt/todo-data

# Create a simple persistent To-Do application
mkdir -p /opt/todo-app

cat > /opt/todo-app/app.py <<'PYEOF'
from flask import Flask, request, redirect

app = Flask(__name__)

DATA_FILE = "/data/todos.txt"

def get_todos():
    try:
        with open(DATA_FILE, "r") as f:
            return [x.strip() for x in f.readlines() if x.strip()]
    except:
        return []

@app.route("/", methods=["GET", "POST"])
def home():

    if request.method == "POST":
        todo = request.form.get("todo")

        if todo:
            with open(DATA_FILE, "a") as f:
                f.write(todo + "\n")

        return redirect("/")

    todos = get_todos()

    html = """
    <!DOCTYPE html>
    <html>
    <head>
        <title>To-Do App</title>
        <style>
            body {
                font-family: Arial;
                margin: 50px;
            }
            input {
                padding: 10px;
                width: 300px;
            }
            button {
                padding: 10px;
            }
        </style>
    </head>
    <body>

        <h1>To-Do Application</h1>

        <form method="POST">
            <input name="todo" placeholder="Enter a task">
            <button type="submit">Add Task</button>
        </form>

        <h2>Tasks</h2>

        <ul>
    """

    for todo in todos:
        html += "<li>" + todo + "</li>"

    html += """
        </ul>

        <p>Data is stored on persistent storage.</p>

    </body>
    </html>
    """

    return html

app.run(host="0.0.0.0", port=80)
PYEOF


cat > /opt/todo-app/Dockerfile <<'DOCKERFILE'
FROM python:3.12-slim

WORKDIR /app

RUN pip install flask

COPY app.py .

EXPOSE 80

CMD ["python", "app.py"]
DOCKERFILE


# Build Docker image
cd /opt/todo-app

docker build -t q10-todo-app .

# Run container with persistent storage
docker run -d \
  --name todo-app \
  -p 80:80 \
  -v /mnt/todo-data:/data \
  q10-todo-app
