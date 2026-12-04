# Backstage (opcional)
```bash
npx @backstage/create-app@latest && cd backstage && yarn dev   # http://localhost:3000
```
Em `app-config.yaml` > `catalog.locations` adicione os arquivos de `backstage/` deste lab (catalog-info.yaml e templates/new-service/template.yaml) e configure `integrations.github` com um token. Edite SEU_USUARIO nos arquivos.
