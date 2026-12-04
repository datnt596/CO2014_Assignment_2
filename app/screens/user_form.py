# Screen 3.1: add, edit and delete one user (table USERS).
# Every change goes through the 2.1 procedures: sp_InsertUser, sp_UpdateUser, sp_DeleteUser.
# The procedures do the real validation; this file only checks what MySQL
# would otherwise reject with a generic message (lengths, date format).
from datetime import date

from flask import Blueprint, flash, redirect, render_template, request, url_for

from db import call_proc, query

bp = Blueprint("user_form", __name__)

MAX_LEN = {"username": 30, "email": 254, "password": 100, "first_name": 50,
           "last_name": 50, "school": 150, "department": 100}
LABELS = {"username": "Username", "email": "Email", "password": "Password",
          "first_name": "First name", "last_name": "Last name",
          "school": "School name", "department": "Department"}


def _read_form():
    """Form values as a dict, plus a list of error messages."""
    f = request.form
    values = {key: f.get(key, "").strip() for key in MAX_LEN}
    values["password"] = f.get("password", "")          # spaces in a password are kept
    values["join_date"] = f.get("join_date", "").strip()
    values["is_learner"] = "is_learner" in f
    values["is_instructor"] = "is_instructor" in f

    errors = []
    for key, limit in MAX_LEN.items():
        if len(values[key]) > limit:
            errors.append(f"{LABELS[key]} must be at most {limit} characters "
                          f"(got {len(values[key])}).")
    values["join_date_value"] = None
    if values["join_date"]:
        try:
            values["join_date_value"] = date.fromisoformat(values["join_date"])
        except ValueError:
            errors.append(f"Join date '{values['join_date']}' is not a valid date (use yyyy-mm-dd).")
    return values, errors


def _load_user(user_id):
    """One user with their roles, or None. Second item is a DB error message."""
    rows, err = query(
        "SELECT u.UserID, u.Username, u.Email, u.FirstName, u.LastName, u.JoinDate, "
        "       l.UserID IS NOT NULL AS IsLearner, i.UserID IS NOT NULL AS IsInstructor, "
        "       i.SchoolName, i.Department "
        "FROM USERS u "
        "LEFT JOIN LEARNER l ON l.UserID = u.UserID "
        "LEFT JOIN INSTRUCTOR i ON i.UserID = u.UserID "
        "WHERE u.UserID = %s", (user_id,))
    if err:
        return None, err
    return (rows[0] if rows else None), None


@bp.route("/users/new", methods=["GET", "POST"])
def new_user():
    values = {"is_learner": True, "is_instructor": False}
    if request.method == "POST":
        values, errors = _read_form()
        for msg in errors:
            flash(msg, "err")
        if not errors:
            rows, err = call_proc("sp_InsertUser", (
                values["username"], values["email"], values["password"],
                values["first_name"], values["last_name"], values["join_date_value"],
                values["is_learner"], values["is_instructor"],
                values["school"], values["department"]))
            if err:
                flash(err, "err")                       # message written by the procedure
            else:
                new_id = rows[0]["NewUserID"]
                flash(f"User '{values['username']}' created (ID {new_id}).", "ok")
                return redirect(url_for("user_form.edit_user", user_id=new_id))
    return render_template("user_form.html", mode="new", values=values, user=None,
                           today=date.today().isoformat())


@bp.route("/users/<int:user_id>/edit", methods=["GET", "POST"])
def edit_user(user_id):
    user, err = _load_user(user_id)
    if err:
        flash(err, "err")
        return redirect(url_for("home"))
    if user is None:
        flash(f"User {user_id} does not exist.", "err")
        return redirect(url_for("user_list.user_list"))

    values = {"username": user["Username"], "email": user["Email"],
              "first_name": user["FirstName"], "last_name": user["LastName"],
              "join_date": user["JoinDate"].isoformat()}

    if request.method == "POST" and request.form.get("action") == "delete":
        _, err = call_proc("sp_DeleteUser", (user_id,))
        if err:
            flash(err, "err")                           # e.g. still manages a classroom
            return redirect(url_for("user_form.edit_user", user_id=user_id))
        flash(f"User '{user['Username']}' deleted.", "ok")
        return redirect(url_for("user_list.user_list"))

    if request.method == "POST":
        values, errors = _read_form()
        for msg in errors:
            flash(msg, "err")
        if not errors:
            _, err = call_proc("sp_UpdateUser", (
                user_id, values["username"], values["email"], values["password"] or None,
                values["first_name"], values["last_name"], values["join_date_value"]))
            if err:
                flash(err, "err")
            else:
                flash("Changes saved.", "ok")
                return redirect(url_for("user_form.edit_user", user_id=user_id))

    return render_template("user_form.html", mode="edit", values=values, user=user,
                           today=date.today().isoformat())
