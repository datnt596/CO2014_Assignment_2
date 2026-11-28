from flask import Flask, render_template
from db import query
from screens.user_form import bp as user_form_bp
from screens.user_list import bp as user_list_bp
from screens.leaderboard import bp as leaderboard_bp

app = Flask (__name__)
app.secret_key = "123"

app.register_blueprint(user_form_bp)
app.register_blueprint(user_list_bp)
app.register_blueprint(leaderboard_bp)

@app.route("/")
def home():
    rows, err = query("SELECT COUNT(*) AS user_count FROM USERS")
    if err == True:
        status = err
    else:
        status = f"Connected: {rows[0]['user_count']} users"
    return render_template("base.html", status=status)


if __name__ == "__main__":
    app.run(debug = True)