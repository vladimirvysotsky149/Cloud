from flask import Flask

app = Flask(__name__)

@app.route('/')
def hello_world():
    return 'Hello, World!'

@app.route('/health')
@app.route('/health/')
def health():
    return {'status': 'healthy'}, 200

@app.route('/ready')
def ready():
    return {'status': 'ready'}, 200


@app.route('/api/')
def api():
    return {'message': 'Hello from backend!'}

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)