#!/bin/sh
set -eu

cd /var/www/html

if [ ! -f wp-config.php ]; then
  echo "Waiting for WordPress files..."
  sleep 5
fi

if ! wp core is-installed --allow-root 2>/dev/null; then
  echo "Installing WordPress..."
  wp core install \
    --url="${WP_URL:-http://localhost:8080}" \
    --title="${WP_TITLE:-Dr. Digambar Baburao Shirke Charitable Trust}" \
    --admin_user="${WP_ADMIN_USER:-admin}" \
    --admin_password="${WP_ADMIN_PASSWORD:-admin123}" \
    --admin_email="${WP_ADMIN_EMAIL:-contact@dbscharitabletrust.org}" \
    --skip-email \
    --allow-root
fi

echo "Installing theme and plugins..."
wp theme install astra --activate --allow-root
wp plugin install astra-sites --activate --allow-root
wp plugin install razorpay-payment-button --activate --allow-root || true
wp plugin install contact-form-7 --activate --allow-root

FORM_ID=$(wp post list --post_type=wpcf7_contact_form --field=ID --allow-root 2>/dev/null | head -1 || true)
if [ -z "${FORM_ID:-}" ]; then
  FORM_ID=$(wp eval '
$id = wp_insert_post([
  "post_type" => "wpcf7_contact_form",
  "post_status" => "publish",
  "post_title" => "Contact form",
]);
if ($id && !is_wp_error($id)) {
  update_post_meta($id, "_form", "[text* your-name placeholder \"Your Name\"]\n[email* your-email placeholder \"Your Email\"]\n[textarea* your-message placeholder \"Your Message\"]\n[submit \"Send Message\"]");
  update_post_meta($id, "_mail", ["subject" => "Trust website contact", "sender" => "[your-email]", "body" => "From: [your-name] <[your-email]>\n\n[your-message]", "recipient" => "contact@dbscharitabletrust.org"]);
  echo $id;
}
' --allow-root)
fi

echo "Importing media from Flask static folder..."
for file in /var/www/static-source/im1.jpeg /var/www/static-source/im2.jpeg \
  /var/www/static-source/img4.jpg /var/www/static-source/img5.jpg \
  /var/www/static-source/img6.jpg /var/www/static-source/upi_qr_code.png \
  /var/www/static-source/logo_dbs.svg; do
  if [ -f "$file" ]; then
    wp media import "$file" --allow-root || true
  fi
done

LOGO_ID=$(wp post list --post_type=attachment --name=logo_dbs --field=ID --allow-root 2>/dev/null | head -1 || true)
if [ -n "${LOGO_ID:-}" ]; then
  wp option update site_icon "$LOGO_ID" --allow-root || true
fi

echo "Creating pages..."
create_or_update_page() {
  slug="$1"
  title="$2"
  content_file="$3"

  existing_id=$(wp post list --post_type=page --name="$slug" --field=ID --allow-root 2>/dev/null | head -1 || true)
  if [ -n "${existing_id:-}" ]; then
    wp post update "$existing_id" --post_title="$title" --post_content="$(cat "$content_file")" --allow-root
    echo "$existing_id"
  else
    wp post create --post_type=page --post_status=publish --post_title="$title" --post_name="$slug" --post_content="$(cat "$content_file")" --porcelain --allow-root
  fi
}

HOME_ID=$(create_or_update_page "home" "Home" "/scripts/content/home.html")
ABOUT_ID=$(create_or_update_page "about-us" "About Us" "/scripts/content/about.html")
IMPACT_ID=$(create_or_update_page "our-impact" "Our Impact" "/scripts/content/impact.html")
SERVICES_ID=$(create_or_update_page "services" "Services" "/scripts/content/services.html")
CONTACT_ID=$(create_or_update_page "contact" "Contact" "/scripts/content/contact.html")
if [ -n "${FORM_ID:-}" ]; then
  CONTACT_CONTENT=$(sed "s/FORM_ID_PLACEHOLDER/${FORM_ID}/g" /scripts/content/contact.html)
  wp post update "$CONTACT_ID" --post_content="$CONTACT_CONTENT" --allow-root
fi
DONATE_ID=$(create_or_update_page "donate" "Donate" "/scripts/content/donate.html")

wp option update show_on_front page --allow-root
wp option update page_on_front "$HOME_ID" --allow-root

echo "Creating navigation menu..."
MENU_ID=$(wp menu list --fields=term_id,name --format=csv --allow-root | awk -F, '$2=="Main Menu"{print $1}' | head -1 || true)
if [ -z "${MENU_ID:-}" ]; then
  wp menu create "Main Menu" --allow-root
  MENU_ID=$(wp menu list --fields=term_id,name --format=csv --allow-root | awk -F, '$2=="Main Menu"{print $1}' | head -1)
fi

for item_id in "$HOME_ID" "$ABOUT_ID" "$IMPACT_ID" "$SERVICES_ID" "$CONTACT_ID" "$DONATE_ID"; do
  wp menu item add-post "$MENU_ID" "$item_id" --allow-root || true
done

wp menu location assign "$MENU_ID" primary --allow-root 2>/dev/null || \
  wp menu location assign "$MENU_ID" primary-menu --allow-root 2>/dev/null || true

wp rewrite structure '/%postname%/' --allow-root
wp rewrite flush --allow-root

wp option update blogdescription "Together Today For A Better Tomorrow" --allow-root

echo ""
echo "WordPress setup complete."
echo "Site: ${WP_URL:-http://localhost:8080}"
echo "Admin: ${WP_URL:-http://localhost:8080}/wp-admin"
echo "User: ${WP_ADMIN_USER:-admin} / ${WP_ADMIN_PASSWORD:-admin123}"
echo ""
echo "Next: Appearance -> Starter Templates -> import a nonprofit layout."
