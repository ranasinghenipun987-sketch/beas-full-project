# Appwrite test users

Create each test identity in Appwrite Authentication using the Console or the Appwrite Users API.

**Important:** the BEAS PostgreSQL `users.id` column is UUID. Set the Appwrite user ID to the exact same UUID when creating the identity. Then insert a matching row in the BEAS `users` table with the same UUID, email, role and status. Do not use arbitrary Appwrite-generated IDs for this project.

Never commit real test passwords or API keys. Use fictional accounts only.
