export default {
  fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === "ocf.pyahu.io") {
      url.hostname = "k8s.pyahu.io";
      return Response.redirect(url, 308);
    }
    return env.ASSETS.fetch(request);
  },
};
