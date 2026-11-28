from flask import Blueprint
from flask import render_template

bp = Blueprint("user_form", __name__)

@bp.route("/users/new")
def new_user():
    return render_template("base.html",status="Screen 3.1 coming soon")