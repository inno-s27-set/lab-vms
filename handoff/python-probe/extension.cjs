exports.activate = () => {
  void require('./tests.cjs').run().catch(error => console.error(error));
};
