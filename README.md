# SocialSync Pro SAAS

> AI-powered social media publishing platform for WooCommerce and Shopify stores.
> Publishes to Facebook, Instagram, Pinterest, TikTok, YouTube, Google My Business, and LinkedIn.

---

## Stack

| Layer       | Technology                              |
|-------------|------------------------------------------|
| Backend     | Node.js 20 + Express                    |
| Frontend    | React 18 + Vite + TailwindCSS           |
| Database    | PostgreSQL 15                           |
| Queue       | BullMQ + Redis                          |
| Storage     | Cloudflare R2 (S3-compatible)           |
| Billing     | LemonSqueezy                            |
| Auth        | JWT + refresh tokens                    |
| Deploy      | Docker Compose / Heroku / Railway        |

---

## Local Development (5 minutes)

```bash
# 1. Clone and install
git clone <repo>
cd socialsync-saas

# 2. Set up environment
cp .env.example .env
# Edit .env — at minimum set AI keys and JWT secrets

# 3. Start Postgres + Redis
docker compose up -d postgres redis

# 4. Install server deps and migrate
cd server && npm install
node src/db/migrate.js

# 5. Start server (in one terminal)
npm run dev

# 6. Install client deps and start (in another terminal)
cd ../client && npm install
npm run dev
```

Open http://localhost:3000 — register, connect a store, and start posting.

---

## Deploy to Railway (easiest — free tier available)

```bash
# 1. Install Railway CLI
npm install -g @railway/cli
railway login

# 2. Create project
railway new
railway add postgresql
railway add redis

# 3. Set environment variables in Railway dashboard
# Copy all values from .env.example and fill them in

# 4. Deploy
railway up

# 5. Set custom domain in Railway dashboard
```

---

## Deploy to Heroku

```bash
# 1. Create app
heroku create your-app-name

# 2. Add Postgres and Redis
heroku addons:create heroku-postgresql:essential-0
heroku addons:create heroku-data-for-redis:mini

# 3. Set env vars (do all keys from .env.example)
heroku config:set JWT_SECRET=your_secret NODE_ENV=production ...

# 4. Deploy
git push heroku main
# Procfile handles migration automatically on release

# 5. For frontend (Vercel is simpler for React)
cd client
vercel --prod
# Set VITE_API_URL=https://your-heroku-app.herokuapp.com
```

---

## Deploy to VPS ($6/mo DigitalOcean or any Linux server)

```bash
# 1. SSH into your server
ssh root@your-server-ip

# 2. Clone the repo
git clone <repo>
cd socialsync-saas

# 3. Copy and edit .env
cp .env.example .env
nano .env   # fill in all API keys

# 4. Run deploy script (installs Docker if needed)
bash deploy.sh

# 5. Point your domain to the server IP
# Set APP_URL and CLIENT_URL in .env to your domain
# Optionally set up nginx as reverse proxy + SSL with Certbot
```

---

## Environment Variables

See `.env.example` for the full list. Minimum required to run:

```
JWT_SECRET              # 64 random chars
JWT_REFRESH_SECRET      # another 64 random chars  
ENCRYPTION_KEY          # 32 random chars (for encrypting OAuth tokens)
OPENAI_API_KEY          # or ANTHROPIC_API_KEY — for AI copy generation
```

Optional but needed for each feature:
- **Meta (Facebook/Instagram):** `META_APP_ID`, `META_APP_SECRET`
- **Pinterest:** `PINTEREST_APP_ID`, `PINTEREST_APP_SECRET`
- **TikTok:** `TIKTOK_CLIENT_KEY`, `TIKTOK_CLIENT_SECRET`
- **YouTube + GMB:** `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`
- **Video generation:** `VIDEO_PROVIDER` + matching key (runway/kling/luma)
- **Billing:** `LEMONSQUEEZY_API_KEY`, `LEMONSQUEEZY_STORE_ID`, plan variant IDs
- **Storage:** `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`

---

## API Reference

### Auth
| Method | Endpoint              | Description         |
|--------|-----------------------|---------------------|
| POST   | /api/auth/register    | Create account      |
| POST   | /api/auth/login       | Login               |
| POST   | /api/auth/refresh     | Refresh token       |
| GET    | /api/auth/me          | Current user        |

### Stores
| Method | Endpoint                    | Description            |
|--------|-----------------------------|------------------------|
| POST   | /api/stores/woocommerce     | Connect WooCommerce    |
| POST   | /api/stores/shopify         | Connect Shopify        |
| POST   | /api/stores/:id/sync        | Sync products          |
| GET    | /api/stores/:id/products    | List products          |

### Posts
| Method | Endpoint                    | Description            |
|--------|-----------------------------|------------------------|
| GET    | /api/posts                  | List posts             |
| POST   | /api/posts                  | Create post            |
| POST   | /api/posts/:id/approve      | Approve post           |
| POST   | /api/posts/:id/publish-now  | Publish immediately    |
| POST   | /api/posts/ai/generate-copy | Generate AI copy       |
| POST   | /api/posts/ai/generate-video| Generate video ad      |
| GET    | /api/posts/ai/jobs/:id      | Poll job status        |

### OAuth (Social Accounts)
| Method | Endpoint                       | Description         |
|--------|--------------------------------|---------------------|
| GET    | /api/oauth/meta/authorize      | Facebook/Instagram  |
| GET    | /api/oauth/pinterest/authorize | Pinterest           |
| GET    | /api/oauth/tiktok/authorize    | TikTok              |
| GET    | /api/oauth/google/authorize    | YouTube + GMB       |
| GET    | /api/oauth/accounts            | List connected      |

---

## Plan Limits

| Plan        | Price  | Seats | AI Credits | Stores | Social Accounts |
|-------------|--------|-------|------------|--------|-----------------|
| Free        | $0     | 1     | 20/mo      | 1      | 3               |
| Solo        | $29/mo | 1     | 200/mo     | 3      | 10              |
| Agency      | $99/mo | 10    | 1,000/mo   | 20     | 50              |
| White Label | $299/mo| 50    | 5,000/mo   | 100    | 200             |

---

## Architecture

```
socialsync-saas/
├── server/src/
│   ├── routes/         auth, oauth, posts, misc (stores/calendar/trends/comments/billing)
│   ├── services/       aiService, storeService, socialPublisher, trendService, encryption
│   ├── workers/        BullMQ: publish, ai, trend, comment workers
│   ├── middleware/     auth, requireWorkspace, requireRole, checkAiCredits
│   ├── db/             pool, migrations (7 migration files)
│   └── index.js        Express server entry
└── client/src/
    ├── pages/          Dashboard, Posts, NewPost, Calendar, Stores,
    │                   Accounts, Trends, Comments, Billing, Settings, Login, Register
    ├── components/     Layout sidebar
    ├── api/            Axios client with all endpoints
    └── store/          Zustand auth + workspace state
```

---

## Adding a New Social Platform

1. Add OAuth handler in `server/src/routes/oauth.js`
2. Add publisher method in `server/src/services/socialPublisher.js`
3. Add platform to the `social_accounts` CHECK constraint in migrations
4. Add platform card in `client/src/pages/AccountsPage.jsx`

---

## License

Commercial — all rights reserved. Do not redistribute.
