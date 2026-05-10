export const apiGet = async (url) => {
    return await fetch(url, {
        method: 'GET',
        headers: {
            'Content-Type': 'application/json'
        }
    });
};

export const apiPut = async (url, data) => {
    return await fetch(url, {
        method: 'PUT',
        headers: {
            'Content-Type': 'application/json',
        },
        body: JSON.stringify(data)
    });
};

export const apiPatch = async (url, data) => {
    return await fetch(url, {
        method: 'PATCH',
        headers: {
            'Content-Type': 'application/json',
        },
        body: JSON.stringify(data)
    });
};

export const apiDelete = async (url, data = null) => {
    const options = {
        method: 'DELETE',
        headers: {
            'Content-Type': 'application/json',
        }
    };

    // DELETE requests may or may not have a body depending on your backend API design
    if (data) {
        options.body = JSON.stringify(data);
    }

    return await fetch(url, options);
};

export const apiPost = async (url, data) => {
    return await fetch(url, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json',
        },
        body: JSON.stringify(data)
    });
};