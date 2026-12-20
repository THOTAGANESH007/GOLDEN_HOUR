"""
Create an admin-panel account, or promote an existing user to an admin role.

Run inside the backend container so it uses the production database:

    docker exec -it golden-hour-api python -m scripts.create_admin --email you@example.com

The password is typed at a hidden prompt (twice) and only its bcrypt hash is
stored. Re-running for the same email resets that account's password and role.
"""
import argparse
import asyncio
import getpass
import sys

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.services import auth_service

ROLES = ("SUPER_ADMIN", "MANAGER", "VIEWER")
MIN_PASSWORD_LENGTH = 12


def check_password(password: str) -> str | None:
    """Return a reason the password is too weak, or None if it is fine."""
    if len(password) < MIN_PASSWORD_LENGTH:
        return f"Password must be at least {MIN_PASSWORD_LENGTH} characters."
    if len(password.encode("utf-8")) > 72:
        return "Password must be at most 72 bytes (bcrypt limit)."
    if password.lower() == password or password.upper() == password:
        return "Password needs both upper- and lower-case letters."
    if not any(c.isdigit() for c in password):
        return "Password needs at least one digit."
    return None


async def upsert_admin(
    db: AsyncSession, email: str, password: str, role: str = "SUPER_ADMIN"
) -> tuple[User, bool]:
    """Create or update the admin user. Returns (user, created)."""
    email = email.strip().lower()
    role = role.upper()
    if role not in ROLES:
        raise ValueError(f"role must be one of {', '.join(ROLES)}")

    user = await auth_service.get_user_by_email(db, email)
    created = user is None
    if created:
        user = User(email=email, consent_given=True)
        db.add(user)

    user.password_hash = auth_service.hash_password(password)
    user.role = role
    user.is_active = True
    user.deleted_at = None
    # Sign out any existing sessions for this account.
    user.refresh_token_hash = None
    await db.commit()
    return user, created


def _prompt_password() -> str:
    while True:
        first = getpass.getpass("New admin password: ")
        problem = check_password(first)
        if problem:
            print(problem, file=sys.stderr)
            continue
        if getpass.getpass("Repeat password: ") != first:
            print("Passwords did not match, try again.", file=sys.stderr)
            continue
        return first


async def _main(email: str, role: str) -> None:
    from app.database import AsyncSessionLocal

    password = _prompt_password()
    async with AsyncSessionLocal() as db:
        user, created = await upsert_admin(db, email, password, role)
    action = "Created" if created else "Updated"
    print(f"{action} {user.role} account for {user.email}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--email", required=True)
    parser.add_argument("--role", default="SUPER_ADMIN", choices=ROLES)
    args = parser.parse_args()
    asyncio.run(_main(args.email, args.role))


if __name__ == "__main__":
    main()
