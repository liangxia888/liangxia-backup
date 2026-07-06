# WeChatFerry Robot - 凉夏微信助手
# 需要先登录微信，然后运行此脚本

from wcferry import Wcf
import time

def main():
    wcf = Wcf()
    
    # 检查登录状态
    print("检查微信登录状态...")
    if not wcf.is_login():
        print("请先登录微信！")
        # 获取登录二维码
        qr = wcf.get_qrcode()
        print(f"扫码登录: {qr}")
        return
    
    print(f"已登录: {wcf.get_self_wxid()}")
    
    # 获取联系人
    contacts = wcf.get_contacts()
    print(f"联系人数量: {len(contacts)}")
    
    # 开始接收消息
    print("开始监听消息...")
    wcf.enable_receiving_msg()
    
    while True:
        try:
            msg = wcf.get_msg()
            if msg:
                print(f"收到消息: {msg.type} from {msg.sender}")
                # 这里可以添加AI回复逻辑
        except Exception as e:
            print(f"错误: {e}")
        time.sleep(0.1)

if __name__ == "__main__":
    main()
