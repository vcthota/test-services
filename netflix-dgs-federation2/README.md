# netflix-dgs-federation2

Local Netflix DGS Federation 2 sample with four subgraphs and an Apollo Router.

## Services

- `products` → `http://127.0.0.1:8081/products/graphql`
- `accounts` → `http://127.0.0.1:8082/accounts/graphql`
- `reviews` → `http://127.0.0.1:8083/reviews/graphql`
- `inventory` → `http://127.0.0.1:8084/inventory/graphql`
- `router` → `http://127.0.0.1:4000/`
- `router health` → `http://127.0.0.1:8090/health`

## Prerequisites

Make sure these commands are available in your shell:

- `java`
- `curl`
- `rover`
- Apollo Router binary as either `apollo-router` or `router`

Rover can be installed with:

```zsh
curl -sSL https://rover.apollo.dev/nix/latest | sh
```

Apollo Router can be installed from the latest GitHub release. For macOS Apple Silicon, one working example is:

```zsh
VERSION="v2.12.0"
ASSET="router-${VERSION}-aarch64-apple-darwin.tar.gz"
curl -L "https://github.com/apollographql/router/releases/download/${VERSION}/${ASSET}" -o /tmp/${ASSET}
tar -xzf /tmp/${ASSET} -C /tmp
mkdir -p "$HOME/.local/bin"
cp /tmp/dist/router "$HOME/.local/bin/apollo-router"
chmod +x "$HOME/.local/bin/apollo-router"
ln -sf "$HOME/.local/bin/apollo-router" "$HOME/.local/bin/router"
echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
```

You can also check the latest releases here:

- <https://github.com/apollographql/router/releases>

When Rover installs or updates the Federation plugin, it may require ELV2 license acceptance. The scripts in this repo already handle that for composition by setting `APOLLO_ELV2_LICENSE=accept`.

## Main stack script

Use the root script `manage-stack.sh` for everything.

### Start all services and the router

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh start all
```

What this does:

1. Builds each selected Spring Boot service
2. Starts the four subgraphs
3. Waits for their GraphQL endpoints
4. Generates `router/supergraph.graphql` using `router/rover-config.yaml`
5. Starts Apollo Router using `router/router.yaml`

### Stop everything

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh stop all
```

### Check status

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh status all
```

### Restart everything

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh restart all
```

## Start or stop individual components

Start one service:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh start products
```

Start only the router:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh start router
```

Stop one component:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
./manage-stack.sh stop router
```

## Useful environment variables

### Skip rebuilds

If jars are already built:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
BUILD_SERVICES=0 ./manage-stack.sh start all
```

### Reuse an existing supergraph

If `router/supergraph.graphql` already exists and you do not want to run composition again:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
REUSE_SUPERGRAPH=1 ./manage-stack.sh start router
```

### Manual Rover compose

If you want to compose the supergraph manually, use:

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2/router
APOLLO_ELV2_LICENSE=accept rover supergraph compose --config ./rover-config.yaml > supergraph.graphql
```

### Skip subgraph readiness checks before router start

```zsh
cd /Users/venkatathota/github-checkin/test-services/netflix-dgs-federation2
WAIT_FOR_SUBGRAPHS=0 ./manage-stack.sh start router
```

## Generated runtime files

During execution, the script writes:

- logs to `.run/logs/`
- pid files to `.run/pids/`
- composed supergraph to `router/supergraph.graphql`

## Compatibility wrappers

These scripts now delegate to `manage-stack.sh`:

- `run-all-services.sh`
- `router/run-local-router.sh`

---

## Sample Federation Queries

Run these against the router at `http://127.0.0.1:4000/`.

### 1. Top products with inventory and reviews (cross-graph join)

```graphql
{
  topProducts(first: 5) {
    upc
    name
    price
    weight
    inStock
    shippingEstimate
    reviews {
      body
      author {
        name
        username
      }
    }
  }
}
```

### 2. Single product with full details

```graphql
{
  product(upc: "UPC011") {
    upc
    name
    price
    weight
    inStock
    shippingEstimate
    reviews {
      id
      body
      author {
        id
        name
        username
      }
    }
  }
}
```

### 3. Current user with their reviews (accounts → reviews join)

```graphql
{
  me {
    id
    name
    username
    reviews {
      id
      body
      product {
        upc
        name
        price
        inStock
      }
    }
  }
}
```

### 4. All users with their reviews

```graphql
{
  users {
    id
    name
    username
    reviews {
      body
      product {
        upc
        name
      }
    }
  }
}
```

### 5. Look up a specific user by ID

```graphql
{
  user(id: "d1a2b3c4-0001-0001-0001-000000000001") {
    id
    name
    username
    reviews {
      body
    }
  }
}
```

### 6. Full supergraph stress query — all four subgraphs in one request

```graphql
{
  me {
    id
    name
    username
    reviews {
      id
      body
      product {
        upc
        name
        price
        weight
        inStock
        shippingEstimate
      }
    }
  }
  topProducts(first: 15) {
    upc
    name
    price
    inStock
    shippingEstimate
    reviews {
      body
      author {
        username
      }
    }
  }
}
```

