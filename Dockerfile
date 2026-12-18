# syntax=docker/dockerfile:1

ARG RUBY_VERSION=3.3.6
ARG NODE_VERSION=22

FROM node:${NODE_VERSION}-slim AS frontend
WORKDIR /frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build && \
    mkdir shell && \
    mv dist/index.html shell/index.html

FROM ruby:${RUBY_VERSION} AS gems
WORKDIR /rails
ENV RAILS_ENV=production \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_WITHOUT=development:test
COPY backend/Gemfile backend/Gemfile.lock ./
COPY backend/vendor/ ./vendor/
RUN bundle install && \
    rm -rf ~/.bundle "${BUNDLE_PATH}"/ruby/*/cache && \
    bundle exec bootsnap precompile --gemfile
COPY backend/ ./
RUN bundle exec bootsnap precompile app/ lib/

FROM ruby:${RUBY_VERSION}-slim
WORKDIR /rails
ENV RAILS_ENV=production \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_WITHOUT=development:test
COPY --from=gems "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=gems /rails /rails
COPY --from=frontend /frontend/dist/ /rails/public/
COPY --from=frontend /frontend/shell/index.html /rails/app/views/frontend/index.html
RUN useradd rails --create-home --shell /bin/bash && \
    chown -R rails:rails db log tmp
USER rails
EXPOSE 3000
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
