"""Key/value settings editable without a deploy (e.g. daily_goal = 50000)."""

from app.extensions import db

DAILY_GOAL_KEY = "daily_goal"


class Setting(db.Model):
    __tablename__ = "settings"

    id = db.Column(db.Integer, primary_key=True)
    key = db.Column(db.String(64), nullable=False, unique=True)
    value = db.Column(db.String(255), nullable=False)

    @classmethod
    def get_int(cls, key: str, default: int) -> int:
        row = db.session.execute(db.select(cls).filter_by(key=key)).scalar_one_or_none()
        try:
            return int(row.value) if row else default
        except ValueError:
            return default

    def __repr__(self) -> str:
        return f"<Setting {self.key}={self.value}>"
