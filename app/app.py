from flask import Flask, render_template
from db import query
from screens.user_form import bp as user_form_bp
from screens.user_list import bp as user_list_bp
from screens.leaderboard import bp as leaderboard_bp


