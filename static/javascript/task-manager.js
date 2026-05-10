import { apiDelete, apiGet, apiPatch, apiPost } from "./libs/api-utils";
export function taskApp() {
    return {
        isAuthenticated: Alpine.$persist(false),
        email: '',
        userEmail: '',
        otpSent: false,
        otpCode: '',
        tasks: [],
        newTaskTitle: '',
        filter: 'All',

        async init(){
            if(this.isAuthenticated){
                await this.checkSession();
            }
        },

        async checkSession() {
            let res = await apiGet(window.AppConfig.urls.get_current_user);
            if (res.ok) {
                let data = await res.json();
                this.userEmail = data.email;
                await this.fetchTasks();
            } else {
                this.isAuthenticated = false;
                this.userEmail = '';
            }
        },

        async sendOtp() {
            if (!this.email) return;
            await apiPost(window.AppConfig.urls.send_otp, { email: this.email });
            this.otpSent = true;
        },

        async verifyOtp() {
            const payload = { email: this.email, code: this.otpCode }
            let res = await apiPost(window.AppConfig.urls.verify_otp, payload);
            if (res.ok) {
                let data = await res.json();
                this.isAuthenticated = true;
                this.userEmail = data.username;
                await this.fetchTasks();
            } else {
                let err_msg = await res.text();
                alert(err_msg || window.AppConfig.i18n.invalid_code);
            }
        },

        async logout() {
            try {
                await apiGet(window.AppConfig.urls.logout);
            } catch (e) {
                console.error("Logout request failed:", e);
            }
            this.isAuthenticated = false;
            this.otpSent = false;
            this.email = '';
            this.otpCode = '';
            this.userEmail = '';
            this.tasks = [];
            location.href = "/";
        },

        async fetchTasks() {
            let res = await apiGet(window.AppConfig.urls.list_tasks);
            this.tasks = await res.json();
        },

        get filteredTasks() {
            if (this.filter === 'All') return this.tasks;
            return this.tasks.filter(t => t.status === this.filter);
        },

        async createTask() {
            if (!this.newTaskTitle.trim()) return;
            await apiPost(window.AppConfig.urls.create_task, { title: this.newTaskTitle });
            this.newTaskTitle = '';
            await this.fetchTasks();
        },

        async updateTaskStatus(id, status) {
            const targetUrl = window.AppConfig.urls.update_task.replace("__ID__", encodeURIComponent(id));
            await apiPatch(targetUrl,{ status });
            await this.fetchTasks();
        },

        async deleteTask(id) {
            const targetUrl = window.AppConfig.urls.delete_task.replace("__ID__", encodeURIComponent(id));
            await apiDelete(targetUrl);
            await this.fetchTasks();
        }
    }
}

document.addEventListener('alpine:init', () => {
    window.Alpine.data('taskApp', taskApp);
});