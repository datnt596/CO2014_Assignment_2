"""Screen 3.2: shared procedure search and calculated learner streaks."""
from datetime import date

from flask import Blueprint, current_app, flash, redirect, render_template, request, url_for
from db import call_proc, query

bp = Blueprint('user_list', __name__)
ROLES = ('all', 'learner', 'instructor', 'both')
SORTS = ('username', 'name', 'email', 'join_date', 'xp')


def _filters(source):
    values = {key: source.get(key, default).strip() for key, default in
              (('keyword', ''), ('role', 'all'), ('from_date', ''),
               ('to_date', ''), ('sort_by', 'username'), ('sort_dir', 'asc'))}
    for key in ('role', 'sort_by', 'sort_dir'):
        values[key] = values[key].lower()
    return values


def _args(values):
    if len(values['keyword']) > 254:
        raise ValueError('Search text must be at most 254 characters.')
    for key, allowed in (('role', ROLES), ('sort_by', SORTS), ('sort_dir', ('asc', 'desc'))):
        if values[key] not in allowed:
            raise ValueError('Invalid ' + key.replace('_', ' ') + '.')
    dates = []
    for key in ('from_date', 'to_date'):
        raw = values[key]
        try:
            parsed = date.fromisoformat(raw) if raw else None
            if parsed and (parsed.isoformat() != raw or parsed.year < 1000):
                raise ValueError()
        except ValueError:
            raise ValueError('Dates must use YYYY-MM-DD and a year of at least 1000.') from None
        dates.append(parsed)
    if all(dates) and dates[0] > dates[1]:
        raise ValueError('From date must not exceed to date.')
    return (values['keyword'] or None, values['role'], *dates,
            values['sort_by'], values['sort_dir'])


@bp.get('/users')
def user_list():
    filters = _filters(request.args)
    users, error, streak_error = [], None, None
    try:
        args = _args(filters)
        users, error = call_proc('sp_SearchUsers', args)
        users = users or []
        if not error:
            ids = [row['UserID'] for row in users if row['IsLearner']]
            streaks = {}
            for start in range(0, len(ids), 500):
                batch = ids[start:start + 500]
                rows, streak_error = query(
                    'SELECT UserID, fn_CurrentStreak(UserID) AS Streak FROM LEARNER '
                    'WHERE UserID IN (' + ','.join(['%s'] * len(batch)) + ')', tuple(batch))
                if streak_error:
                    break
                streaks.update({row['UserID']: row['Streak'] for row in rows})
            for row in users:
                row['Streak'] = None if streak_error else streaks.get(row['UserID'])
    except ValueError as exc:
        error = str(exc)
    except Exception:
        current_app.logger.exception('User list retrieval failed')
        error = 'Unable to load users. Please try again.'
    return render_template('user_list.html', users=users, filters=filters,
                           error=error, streak_error=streak_error,
                           roles=ROLES, sorts=SORTS)


@bp.post('/users/<int:user_id>/delete')
def delete_user(user_id):
    filters = _filters(request.form)
    try:
        _args(filters)
    except ValueError:
        filters = {}
    try:
        before, error = query('SELECT UserID FROM USERS WHERE UserID=%s', (user_id,))
        if error:
            flash(error, 'err')
        elif not before:
            flash('User does not exist.', 'err')
        else:
            _, error = call_proc('sp_DeleteUser', (user_id,))
            if error:
                flash(error, 'err')
            else:
                after, error = query('SELECT UserID FROM USERS WHERE UserID=%s', (user_id,))
                if error:
                    flash('Deletion outcome could not be verified. ' + error, 'err')
                elif after:
                    flash('Deletion did not remove the user. The shared procedure may be incomplete.', 'err')
                else:
                    flash('User deleted.', 'ok')
    except Exception:
        current_app.logger.exception('User deletion failed')
        flash('Unable to verify deletion. Reload the list before trying again.', 'err')
    return redirect(url_for('user_list.user_list', **filters))
