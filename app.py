from datetime import datetime

from flask import Flask, jsonify, render_template, request
from flask_cors import CORS

import config

app = Flask(__name__)
CORS(app)


def trust_context():
    return {
        "trust": {
            "name": config.TRUST_NAME,
            "motto": config.TRUST_MOTTO,
            "established": config.TRUST_ESTABLISHED,
            "registration_number": config.TRUST_REGISTRATION_NUMBER,
            "registration_act": config.TRUST_REGISTRATION_ACT,
            "address": config.TRUST_ADDRESS,
            "email": config.TRUST_EMAIL,
            "phone": config.TRUST_PHONE,
        },
        "impact_stats": config.IMPACT_STATS,
        "current_year": datetime.now().year,
    }


@app.context_processor
def inject_globals():
    return trust_context()


@app.route("/")
def home():
    return render_template("index.html", active_page="home")


@app.route("/about")
def about():
    return render_template("about.html", active_page="about")


@app.route("/impact")
def impact():
    return render_template("impact.html", active_page="impact")


@app.route("/services")
def services():
    return render_template("services.html", active_page="services")


@app.route("/contact", methods=["GET", "POST"])
def contact():
    if request.method == "GET":
        return render_template("contact.html", active_page="contact")

    data = request.json or {}
    name = data.get("name")
    email = data.get("email")
    message = data.get("message")
    if not all([name, email, message]):
        return jsonify({"success": False, "message": "All fields are required."}), 400

    print(f"Contact Message:\nFrom: {name} <{email}>\nMessage: {message}")
    return jsonify(
        {"success": True, "message": "Your message has been received. We will contact you soon!"}
    )


@app.route("/donation", methods=["GET"])
def donation_form():
    return render_template("donation.html", active_page="donation")


@app.route("/donate", methods=["POST"])
def donate():
    data = request.json or {}

    name = data.get("name")
    email = data.get("email")
    amount = data.get("amount")
    purpose = data.get("purpose")
    message = data.get("message")

    if not all([name, email, amount, purpose]):
        return jsonify({"success": False, "message": "Missing required fields"}), 400

    print(
        f"Donation received:\n"
        f"Name: {name}\nEmail: {email}\nAmount: Rs.{amount}\nPurpose: {purpose}\nMessage: {message}"
    )
    return jsonify({"success": True, "message": "Thank you for your donation!"})


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5050, debug=True)
