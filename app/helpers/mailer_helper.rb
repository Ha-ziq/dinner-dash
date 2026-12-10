# Inline styles for emails. Email apps ignore stylesheets and Tailwind classes, so every tag
# carries its own style attribute. The colors are the tokens from docs/ui-guidelines.md.
module MailerHelper
  SANS = "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif".freeze
  SERIF = "'Iowan Old Style', 'Palatino Linotype', Palatino, Georgia, serif".freeze

  EMAIL_STYLES = {
    page: "margin:0;padding:0;background-color:#F6F1E8;",
    wrapper: "padding:32px 12px;background-color:#F6F1E8;",
    brand: "padding:0 4px 16px;font-family:#{SERIF};font-size:20px;font-weight:700;color:#1F3A2E;",
    card: "padding:32px 28px;background-color:#FFFFFF;border:1px solid #E3D9C9;border-radius:12px;" \
          "font-family:#{SANS};font-size:16px;line-height:24px;color:#1E1A16;",
    footer: "padding:16px 4px 0;font-family:#{SANS};font-size:12px;line-height:18px;color:#6A6158;",
    eyebrow: "margin:0 0 8px;font-size:12px;font-weight:600;letter-spacing:0.12em;text-transform:uppercase;color:#B8432F;",
    heading: "margin:0 0 12px;font-family:#{SERIF};font-size:26px;line-height:32px;font-weight:600;color:#1E1A16;",
    section: "margin:28px 0 8px;font-family:#{SERIF};font-size:18px;line-height:24px;font-weight:600;color:#1E1A16;",
    text: "margin:0 0 16px;",
    muted: "margin:0;font-size:14px;line-height:20px;color:#6A6158;",
    table: "width:100%;border-collapse:collapse;",
    cell: "padding:10px 0;border-bottom:1px solid #E3D9C9;vertical-align:top;",
    amount_cell: "padding:10px 0 10px 16px;border-bottom:1px solid #E3D9C9;vertical-align:top;text-align:right;white-space:nowrap;",
    sum_label: "padding:4px 0;color:#6A6158;",
    sum_amount: "padding:4px 0 4px 16px;text-align:right;white-space:nowrap;",
    total_label: "padding:10px 0 0;border-top:1px solid #E3D9C9;font-size:18px;font-weight:600;",
    total_amount: "padding:10px 0 0 16px;border-top:1px solid #E3D9C9;font-size:18px;font-weight:600;text-align:right;white-space:nowrap;",
    button_row: "margin:28px 0 0;",
    button: "display:inline-block;padding:12px 20px;border-radius:8px;background-color:#B8432F;color:#FFFFFF;" \
            "font-weight:600;text-decoration:none;"
  }.freeze

  def email_style(name)
    EMAIL_STYLES.fetch(name)
  end
end
