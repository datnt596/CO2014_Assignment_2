# Screen 3.3: course leaderboard (calls sp_CourseLeaderboard) and, when a
# learner is clicked, that learner's progress (calls fn_CourseProgress).
from datetime import date

from flask import Blueprint, flash, render_template, request

from db import call_proc, query

bp = Blueprint("leaderboard", __name__)

INT_MAX = 2147483647  # MySQL INT


def _to_int(text):
    """Whole number or None (so '12abc', '1.5' and '' all give None)."""
    try:
        return int(text)
    except (TypeError, ValueError):
        return None


def _read_filters(args, course_ids):
    """Validate the search form. Returns (clean values, list of error messages)."""
    errors = []
    raw = {k: args.get(k, "").strip()
           for k in ("course_id", "from_date", "to_date", "min_xp")}
    clean = {"course_id": None, "from_date": None, "to_date": None, "min_xp": 0}

    # course (required)
    if not raw["course_id"]:
        errors.append("Please choose a course.")
    else:
        cid = _to_int(raw["course_id"])
        if cid is None or cid not in course_ids:
            errors.append(f"Course '{raw['course_id']}' does not exist.")
        else:
            clean["course_id"] = cid

    # date range (both optional)
    for key, label in (("from_date", "From date"), ("to_date", "To date")):
        if raw[key]:
            try:
                clean[key] = date.fromisoformat(raw[key])
            except ValueError:
                errors.append(f"{label} '{raw[key]}' is not a valid date (use yyyy-mm-dd).")
    if clean["from_date"] and clean["to_date"] and clean["from_date"] > clean["to_date"]:
        errors.append(f"From date ({clean['from_date']}) is later than "
                      f"To date ({clean['to_date']}).")

    # minimum XP (optional, default 0)
    if raw["min_xp"]:
        xp = _to_int(raw["min_xp"])
        if xp is None or xp < 0 or xp > INT_MAX:
            errors.append(f"Minimum XP '{raw['min_xp']}' must be a whole number "
                          f"between 0 and {INT_MAX}.")
        else:
            clean["min_xp"] = xp

    return clean, errors


@bp.route("/leaderboard")
def leaderboard():
    # courses for the drop-down
    courses, err = query("SELECT CourseID, Title FROM COURSE ORDER BY Title")
    if err:
        flash(f"Could not load the course list: {err}", "err")
        courses = []
    course_ids = {c["CourseID"] for c in courses}

    form = {k: request.args.get(k, "").strip()
            for k in ("course_id", "from_date", "to_date", "min_xp", "learner_id")}
    rows = None          # None = no search yet, [] = searched but nobody matched
    progress = None
    progress_who = None

    # run the search only after the form was submitted
    if "course_id" in request.args:
        clean, errors = _read_filters(request.args, course_ids)
        for msg in errors:
            flash(msg, "err")

        if not errors:
            rows, err = call_proc("sp_CourseLeaderboard",
                                  (clean["course_id"], clean["from_date"],
                                   clean["to_date"], clean["min_xp"]))
            if err:
                flash(err, "err")
                rows = None

            # a learner was clicked: show progress in this course
            if rows is not None and form["learner_id"]:
                learner_id = _to_int(form["learner_id"])
                if learner_id is None:
                    flash(f"Learner id '{form['learner_id']}' is not a number.", "err")
                else:
                    result, err = query("SELECT fn_CourseProgress(%s, %s) AS Progress",
                                        (learner_id, clean["course_id"]))
                    if err:
                        flash(err, "err")   # e.g. "Learner 7 is not enrolled in course ..."
                    else:
                        progress = float(result[0]["Progress"])
                        progress_who = next(
                            (r for r in rows if r["UserID"] == learner_id),
                            {"UserID": learner_id, "Username": f"#{learner_id}", "FullName": ""})

    return render_template("leaderboard.html", courses=courses, form=form,
                           rows=rows, progress=progress, progress_who=progress_who)
