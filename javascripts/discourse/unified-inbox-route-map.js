export default {
  resource: "userPrivateMessages",
  map() {
    this.route("unified", { path: "/unified" });
  },
};
