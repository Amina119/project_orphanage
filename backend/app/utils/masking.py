"""Masking of personal data in admin responses and exports."""


def mask_phone(phone: str | None) -> str | None:
    """'237677123445' → '6XX XX XX 45'. Admins never see full numbers:
    it limits the damage if an admin account or an export leaks."""
    if not phone:
        return None
    national = phone[3:] if phone.startswith("237") and len(phone) == 12 else phone
    if len(national) != 9:
        return "XXX XX XX XX"
    return f"{national[0]}XX XX XX {national[-2:]}"
