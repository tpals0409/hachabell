# 빌드 단계는 빌드하는 기계의 아키텍처에서 돌고 Go가 대상 아키텍처로 교차 컴파일함.
# 마지막 단계에 RUN이 없어 amd64 러너가 arm64 이미지를 QEMU 없이 만듦(ARM 러너는 공개 저장소에서만 무료).
FROM --platform=$BUILDPLATFORM golang:1.24-alpine AS build
ARG TARGETOS=linux
ARG TARGETARCH=arm64
WORKDIR /src
COPY go.mod main.go ./
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /relay .

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /relay /relay
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/relay"]
