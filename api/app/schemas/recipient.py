from marshmallow import Schema, ValidationError, fields, validate


def valid_text(value):
    if not value.strip():
        raise ValidationError("This can't be blank.")
    if "\x00" in value:
        raise ValidationError("Please remove any hidden characters.")


def text_field(name, label, longest):
    return fields.String(
        data_key=name,
        required=True,
        validate=[valid_text, validate.Length(max=longest, error=f"{label} is too long.")],
        error_messages={
            "required": f"{label} is required.",
            "null": f"{label} is required.",
            "invalid": f"{label} must be text.",
        },
    )


class RecipientSchema(Schema):
    full_name = text_field("fullName", "Name", 100)
    phone = text_field("phone", "Phone number", 30)
    pinned = fields.Boolean()
