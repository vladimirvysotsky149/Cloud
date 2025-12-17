Перед началом работы нужно загрузить в кластер Docker образ для backend приложения (либо использовать любой другой готовый образ, изменив ссылку на образ) и установить Ingress?контроллер.

Для развертывания приложения kubectl:

    kubectl apply -f .

Для развертывания приложения через Helm:

    helm install my-release ./my-web-app -n production --create-namespace
