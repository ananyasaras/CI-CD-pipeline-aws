from flask import Flask, jsonify

app = Flask(__name__)


@app.route("/health")
def health():
    """Used by the ALB target group AND by CodeDeploy's ValidateService hook."""
    return jsonify(status="ok"), 200


@app.route("/")
def index():
    return jsonify(message="Hello from the CI/CD pipeline demo app"), 200


@app.route("/version")
def version():
    import os
    return jsonify(version=os.environ.get("APP_VERSION", "dev")), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
