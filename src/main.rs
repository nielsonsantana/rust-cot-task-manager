rust_i18n::i18n!("locales", fallback = "en");

mod admin;
mod api_auth;
mod api_tasks;
mod config;
mod cqrs;
mod models;
mod migrations;
mod auth_extractor;
mod middlewares;

use http::header;
use cot::response::Response;
use cot::static_files::StaticFile;
use async_trait::async_trait;
use cot::admin::{AdminApp, AdminModelManager, DefaultAdminModelManager};
use cot::openapi::swagger_ui::SwaggerUi;
use cot::router::method::openapi::{api_post, api_get, api_delete, api_patch};
use cot::auth::db::{DatabaseUser, DatabaseUserApp};
use cot::cli::CliMetadata;
use cot::db::migrations::SyncDynMigration;
use cot::middleware::{AuthMiddleware, LiveReloadMiddleware, SessionMiddleware};
use cot::project::{MiddlewareContext, RegisterAppsContext, RootHandler, RootHandlerBuilder};
use cot::router::{Route, Router, Urls};
use cot::html::Html;
use cot::static_files::StaticFilesMiddleware;
use cot::session::db::SessionApp;
use cot::{App, AppBuilder, Project, ProjectContext, static_files};
use cot::Template;
use cot::response::IntoResponse;

use middlewares::locale_middleware::{LocaleMiddleware, LocaleStrategy};

#[derive(Template)]
#[template(path = "index.html")]
struct IndexTemplate<'a> {
    urls: &'a Urls,
}

#[derive(Template)]
#[template(path = "javascript/config.js.html")]
struct ConfigTemplate<'a> {
    urls: &'a Urls,
}

async fn index(urls: Urls) -> cot::Result<Html> {
    let template = IndexTemplate { urls: &urls };

    Ok(Html::new(template.render()?))
}

async fn config_js(urls: Urls) -> cot::Result<impl IntoResponse> {
    let template = ConfigTemplate { urls: &urls };
    let body = template.render()?;
    
    Ok(Response::new(body.into())
        .with_header(header::CONTENT_TYPE, "application/javascript")
        // .with_header(header::CACHE_CONTROL, "public, max-age=3600")
        .into_response())
}

struct TaskManagerApp;

#[async_trait]
impl App for TaskManagerApp {
    fn name(&self) -> &'static str {
        env!("CARGO_CRATE_NAME")
    }

    async fn init(&self, context: &mut ProjectContext) -> cot::Result<()> {
        let user = DatabaseUser::get_by_username(context.database(), "admin").await?;
        if user.is_none() {
            DatabaseUser::create_user(context.database(), "admin", "admin").await?;
        }

        Ok(())
    }

    fn admin_model_managers(&self) -> Vec<Box<dyn AdminModelManager>> {
        vec![
            Box::new(DefaultAdminModelManager::<models::Task>::new())
        ]
    }

    fn migrations(&self) -> Vec<Box<SyncDynMigration>> {
        cot::db::migrations::wrap_migrations(migrations::MIGRATIONS)
    }

    fn router(&self) -> Router {
        Router::with_urls([
            Route::with_handler_and_name("/", index, "index"),
            Route::with_handler_and_name("/js/config.js", config_js, "config_js"),
            
            // Auth Resources
            Route::with_api_handler_and_name("/api/auth/otp", api_post(api_auth::auth::send_otp), "send_otp"),
            Route::with_api_handler_and_name("/api/auth/verify_otp", api_post(api_auth::auth::verify_otp), "verify_otp"),
            Route::with_api_handler_and_name("/api/auth/me", api_get(api_auth::auth::get_current_user), "get_current_user"),
            Route::with_api_handler_and_name("/api/auth/logout", api_get(api_auth::auth::logout), "logout"),
            
            // Task Resources - Using AuthenticatedUser extractor for isolation
            Route::with_api_handler_and_name("/api/tasks", api_get(api_tasks::tasks::list_tasks), "list_tasks"),
            Route::with_api_handler_and_name("/api/tasks/create", api_post(api_tasks::tasks::create_task), "create_task"),
            Route::with_api_handler_and_name("/api/tasks/{id}/update", api_patch(api_tasks::tasks::update_task), "update_task"),
            Route::with_api_handler_and_name("/api/tasks/{id}/delete", api_delete(api_tasks::tasks::delete_task), "delete_task"),
        ])
    }

    fn static_files(&self) -> Vec<StaticFile> {
        static_files!(
            "javascript/dist/task-manager.bundle.js",
        )
    }
}

struct TaskManagerProject;

impl Project for TaskManagerProject {
    fn cli_metadata(&self) -> CliMetadata {
        cot::cli::metadata!()
    }

    fn register_apps(&self, apps: &mut AppBuilder, _context: &RegisterAppsContext) {
        apps.register_with_views(AdminApp::new(), "/admin");
        apps.register_with_views(TaskManagerApp, "");
        apps.register(DatabaseUserApp::new());
        apps.register(SessionApp::new());
        apps.register_with_views(SwaggerUi::new(), "/swagger");
    }

    fn middlewares(
        &self,
        handler: RootHandlerBuilder,
        context: &MiddlewareContext,
    ) -> RootHandler {
        handler
            .middleware(
                LocaleMiddleware::with_locales(vec!["en", "pt-BR"])
                .with_strategy(LocaleStrategy::Path)
                .with_path_mapping(&[
                    ("pt", "pt-BR"),
                ])
                .with_default_locale("en")
            )
            .middleware(StaticFilesMiddleware::from_context(context))
            .middleware(AuthMiddleware::new())
            .middleware(SessionMiddleware::from_context(context)) 
            .middleware(LiveReloadMiddleware::from_context(context))
            .build()
    }
}

#[cot::main]
fn main() -> impl Project {
    TaskManagerProject
}