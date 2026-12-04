import java.util.ArrayList;
import java.util.List;

public class PromotionDemo {
    public static void main(String[] args) {
        int liveCount = args.length > 0 ? Integer.parseInt(args[0]) : 10;
        int liveKb    = args.length > 1 ? Integer.parseInt(args[1]) : 2;
        int rounds    = args.length > 2 ? Integer.parseInt(args[2]) : 40;

        // 固定的长期存活对象：第一轮就活着，一直到最后
        List<byte[]> survivors = new ArrayList<>();
        for (int i = 0; i < liveCount; i++) {
            survivors.add(new byte[liveKb * 1024]);
        }

        // 每轮制造短命垃圾占满 Eden，触发 Young GC
        for (int r = 0; r < rounds; r++) {
            for (int i = 0; i < 4000; i++) {
                byte[] garbage = new byte[2 * 1024];
                garbage[0] = 1;
            }
        }
        System.out.println("done, survivors=" + survivors.size());
    }
}
